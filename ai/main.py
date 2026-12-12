from contextlib import asynccontextmanager
from io import BytesIO
import json
from pathlib import Path
from typing import Optional

import cv2
from fastapi import FastAPI, File, Form, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
import numpy as np
import open_clip
from PIL import Image, ImageOps
import torch
import torch.nn as nn
from torchvision import models, transforms

# ---------------------------------------------------------------------------
# 1. Yollar ve Sabitler
# ---------------------------------------------------------------------------
PROJECT_ROOT = Path(__file__).resolve().parent
DISEASE_MODEL_PATH = PROJECT_ROOT / "models/best_resnet50_v130.pt"
MAPPING_PATH = PROJECT_ROOT / "config/api_contract_mapping.json"
CLASS_MAP_PATH = PROJECT_ROOT / "config/class_mapping.json"

SPECIES_CONFIDENCE_THRESHOLD = 0.0  # Eşik kapatıldı: Her fotoğrafta türü doğrudan döndürür
DISEASE_TEMPERATURE = 1.4
TOTAL_DISEASE_RATIO = 0.80          # Toplam hastalık yükü >= healthy * 0.80 ise baskın hastalığı seç
CLOSE_MATCH_RATIO = 0.75
CLIP_LOW_CONF_THRESHOLD = 0.60      # CLIP güveni bu değerin altındaysa ResNet50 geri bildirimini kontrol et
CLIP_MARGIN_THRESHOLD = 0.20        # İlk iki CLIP türü arasındaki fark bundan küçükse belirsiz say
MIN_RESNET_OVERRIDE_CONF = 0.25     # ResNet50 sınıfının türü değiştirebilmesi için gereken minimum olasılık
MODEL_VERSION = "1.3.3-clip-direct"

SPECIES_PROMPTS: dict[str, list[str]] = {
    "aloe": [
        "a photo of an aloe vera plant with thick fleshy succulent leaves and toothed edges",
        "a close-up photo of aloe vera leaves with brown spots or sunburn",
        "a potted aloe succulent rosette with plump pointed green leaves",
        "cut or detached thick gel-filled aloe vera leaves",
    ],
    "cactus": [
        "a photo of a spiny cactus plant with sharp needles and ribbed green stem",
        "a close-up photo of a columnar or prickly pear cactus with areoles and spines",
        "a potted desert cactus plant indoors",
        "a green cactus stem with white cottony scale insects or spines",
    ],
    "money_plant": [
        "a photo of a pothos money plant with heart-shaped glossy green and yellow variegated leaves",
        "a climbing or trailing epipremnum aureum devil's ivy houseplant",
        "a close-up of a heart-shaped pothos leaf with brown or yellow spots",
        "a potted golden pothos vine plant indoors",
    ],
    "snake_plant": [
        "a photo of a snake plant sansevieria with tall stiff upright sword-shaped leaves",
        "variegated sansevieria mother-in-law's tongue leaves with horizontal banding and yellow edges",
        "a close-up of long flat rigid snake plant leaves, healthy or withered",
        "detached flat sword-shaped sansevieria leaves",
    ],
    "spider_plant": [
        "a photo of a spider plant chlorophytum comosum with long narrow arching grass-like striped leaves",
        "a cascading indoor spider plant with thin green and white ribbon foliage",
        "a close-up of slender arching spider plant leaves with brown tips",
        "a hanging or potted chlorophytum spider plant rosette",
    ],
}

IMAGENET_TF = transforms.Compose([
    transforms.ToTensor(),
    transforms.Normalize(mean=[0.485, 0.456, 0.406], std=[0.229, 0.224, 0.225]),
])

state = {}


# ---------------------------------------------------------------------------
# 2. Yardımcı Fonksiyonlar
# ---------------------------------------------------------------------------
def build_resnet50(num_classes: int = 16, dropout: float = 0.35) -> nn.Module:
    model = models.resnet50(weights=None)
    model.fc = nn.Sequential(
        nn.Dropout(p=dropout),
        nn.Linear(model.fc.in_features, num_classes),
    )
    return model


def load_class_names(ckpt_classes: Optional[list[str]] = None) -> list[str]:
    if ckpt_classes:
        return list(ckpt_classes)

    with open(CLASS_MAP_PATH, "r", encoding="utf-8") as f:
        raw = json.load(f)

    if isinstance(raw.get("classes"), list):
        ordered = sorted(
            raw["classes"],
            key=lambda x: int(x.get("id", x.get("index", x.get("class_id")))),
        )
        return [item.get("class_name", item.get("name", item.get("code"))) for item in ordered]
    if isinstance(raw.get("classes"), dict):
        items = raw["classes"].items()
        if str(next(iter(raw["classes"].keys()))).isdigit():
            return [v for _, v in sorted(items, key=lambda kv: int(kv[0]))]
        return [k for k, _ in sorted(items, key=lambda kv: int(kv[1]))]
    raise RuntimeError("class_mapping.json okunamadı.")


def load_species_list(class_names: list[str]) -> list[dict]:
    if MAPPING_PATH.exists():
        with open(MAPPING_PATH, "r", encoding="utf-8") as f:
            raw = json.load(f)

        for key in ("species", "species_list", "species_mapping", "supported_species"):
            val = raw.get(key)
            if isinstance(val, list) and val:
                out = []
                for i, item in enumerate(val):
                    code = item.get("species_code") or item.get("code") or item.get("name")
                    idx = item.get("ai_class_index") if "ai_class_index" in item else item.get("id", i)
                    if code:
                        out.append({"species_code": code, "ai_class_index": int(idx)})
                if out:
                    return sorted(out, key=lambda x: x["ai_class_index"])
            if isinstance(val, dict) and val:
                out = []
                for k, v in val.items():
                    if isinstance(v, dict):
                        idx = v.get("ai_class_index", v.get("id", 0))
                        out.append({"species_code": k, "ai_class_index": int(idx)})
                    elif str(k).isdigit():
                        out.append({"species_code": str(v), "ai_class_index": int(k)})
                    else:
                        out.append({"species_code": str(k), "ai_class_index": int(v)})
                if out:
                    return sorted(out, key=lambda x: x["ai_class_index"])

    seen = []
    for cls_name in class_names:
        if cls_name.endswith("_healthy"):
            sp_code = cls_name[: -len("_healthy")]
            if sp_code not in seen:
                seen.append(sp_code)
    return [{"species_code": code, "ai_class_index": i} for i, code in enumerate(sorted(seen))]


def preprocess_letterbox(pil_img: Image.Image, size: int = 320) -> torch.Tensor:
    arr = np.asarray(pil_img, dtype=np.uint8)
    h, w = arr.shape[:2]
    s = min(size / w, size / h)
    nw, nh = max(1, round(w * s)), max(1, round(h * s))
    interp = cv2.INTER_AREA if s < 1.0 else cv2.INTER_CUBIC
    tmp = cv2.resize(arr, (nw, nh), interpolation=interp)
    px, py = (size - nw) // 2, (size - nh) // 2
    out = np.zeros((size, size, 3), dtype=np.uint8)
    out[py : py + nh, px : px + nw] = tmp
    return IMAGENET_TF(Image.fromarray(out))


def decode_uploaded_image(raw_bytes: bytes) -> Image.Image:
    try:
        im = Image.open(BytesIO(raw_bytes))
        im = ImageOps.exif_transpose(im)
        if im.mode in ("RGBA", "LA", "P"):
            rgba = im.convert("RGBA")
            bg = Image.new("RGBA", rgba.size, (255, 255, 255, 255))
            im = Image.alpha_composite(bg, rgba)
        return im.convert("RGB")
    except Exception as exc:
        raise HTTPException(status_code=400, detail=f"Geçersiz görüntü dosyası: {exc}") from exc


def intra_species_softmax(logits_1d: np.ndarray, idxs: list[int]) -> np.ndarray:
    sub = logits_1d[idxs].astype(np.float64)
    sub = sub - np.max(sub)
    exp_sub = np.exp(sub)
    s = float(np.sum(exp_sub))
    return (exp_sub / s) if s > 1e-12 else (np.ones(len(idxs), dtype=np.float64) / len(idxs))


def resolve_target_species(
    species_list: list[dict],
    species_probs: dict[str, float],
    combined_probs_16: np.ndarray,
    sp_to_indices: dict[str, list[int]],
    class_names: list[str],
) -> dict:
    """
    CLIP tür tahmini belirsizse (< 0.60 veya ilk iki tür farkı < 0.20),
    16 sınıf içindeki en yüksek birleşik olasılığa bakarak türü düzeltir.
    """
    ranked_species = sorted(
        species_list,
        key=lambda sp: species_probs[sp["species_code"]],
        reverse=True,
    )
    top_sp = ranked_species[0]
    top_sp_code = top_sp["species_code"]
    top_conf = species_probs[top_sp_code]
    second_conf = species_probs[ranked_species[1]["species_code"]] if len(ranked_species) > 1 else 0.0

    is_uncertain = (
        top_conf < CLIP_LOW_CONF_THRESHOLD
        or (top_conf - second_conf) < CLIP_MARGIN_THRESHOLD
    )

    if is_uncertain and len(combined_probs_16) > 0:
        best_global_idx = int(np.argmax(combined_probs_16))
        best_global_prob = float(combined_probs_16[best_global_idx])
        best_global_cls = class_names[best_global_idx]

        top_sp_indices = sp_to_indices.get(top_sp_code, [])
        top_sp_best_prob = max(
            (float(combined_probs_16[i]) for i in top_sp_indices),
            default=0.0,
        )

        if best_global_prob >= MIN_RESNET_OVERRIDE_CONF and best_global_prob > top_sp_best_prob:
            for sp in species_list:
                if best_global_cls.startswith(f"{sp['species_code']}_"):
                    return sp

    return top_sp

def calibrate_snake_plant_variegation(
    probs_16: np.ndarray,
    class_names: list[str],
    target_sp_code: str,
) -> np.ndarray:
    """
    Sağlıklı snake_plant varyetelerindeki (Laurentii sarı şerit veya Zeylanica enine bant)
    sınır durum yanlış pozitiflerini dengeler; belirgin hastalıkları maskelemez.
    """
    if target_sp_code != "snake_plant":
        return probs_16

    try:
        wither_idx = class_names.index("snake_plant_leaf_withering")
        anthrac_idx = class_names.index("snake_plant_anthracnose")
        healthy_idx = class_names.index("snake_plant_healthy")
    except ValueError:
        return probs_16

    wither = float(probs_16[wither_idx])
    anthrac = float(probs_16[anthrac_idx])
    healthy = float(probs_16[healthy_idx])

    # Durum 1: Sarı kenarlı (Laurentii) - wither baskın, anthrac düşük
    if wither < 0.75 and anthrac < 0.12 and healthy > 0.07:
        transfer = wither * 0.45
        probs_16 = probs_16.copy()
        probs_16[wither_idx] = wither - transfer
        probs_16[healthy_idx] = healthy + transfer

    # Durum 2: Enine desenli (Zeylanica) - wither ve anthrac düşük-orta bandında sıkışmış
    # Durum 2: Enine desenli / çiçekli (Zeylanica) - wither ve anthrac düşük-orta bandında
    elif wither < 0.35 and anthrac < 0.30 and healthy > 0.06:
        w_transfer = wither * 0.55
        a_transfer = anthrac * 0.55
        probs_16 = probs_16.copy()
        probs_16[wither_idx] = wither - w_transfer
        probs_16[anthrac_idx] = anthrac - a_transfer
        probs_16[healthy_idx] = healthy + w_transfer + a_transfer

    return probs_16

# ---------------------------------------------------------------------------
# 3. Uygulama Yaşam Döngüsü
# ---------------------------------------------------------------------------
@asynccontextmanager
async def lifespan(app: FastAPI):
    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")

    dis_ckpt = torch.load(DISEASE_MODEL_PATH, map_location=device, weights_only=False)
    class_names = load_class_names(dis_ckpt.get("class_names"))
    species_list = load_species_list(class_names)

    species_to_class_indices: dict[str, list[int]] = {sp["species_code"]: [] for sp in species_list}
    healthy_class_by_species: dict[str, int] = {}

    for idx, cls_name in enumerate(class_names):
        for sp in species_list:
            sp_code = sp["species_code"]
            if cls_name.startswith(sp_code + "_"):
                species_to_class_indices[sp_code].append(idx)
                if cls_name == f"{sp_code}_healthy":
                    healthy_class_by_species[sp_code] = idx
                break

    disease_model = build_resnet50(num_classes=len(class_names), dropout=0.35).to(device)
    disease_model.load_state_dict(dis_ckpt["model_state_dict"])
    disease_model.eval()

    clip_model, _, clip_preprocess = open_clip.create_model_and_transforms(
        "ViT-B-32", pretrained="laion2b_s34b_b79k", device=device
    )
    clip_model.eval()
    tokenizer = open_clip.get_tokenizer("ViT-B-32")

    species_text_embeddings: dict[str, torch.Tensor] = {}
    with torch.no_grad():
        for sp in species_list:
            sp_code = sp["species_code"]
            prompts = SPECIES_PROMPTS.get(sp_code, [f"a photo of a {sp_code.replace('_', ' ')} plant"])
            tokens = tokenizer(prompts).to(device)
            text_feats = clip_model.encode_text(tokens)
            text_feats = text_feats / text_feats.norm(dim=-1, keepdim=True)
            mean_feat = text_feats.mean(dim=0)
            species_text_embeddings[sp_code] = mean_feat / mean_feat.norm()

    state["device"] = device
    state["dis_img_size"] = int(dis_ckpt.get("img_size", 320))
    state["class_names"] = class_names
    state["species_list"] = species_list
    state["species_to_class_indices"] = species_to_class_indices
    state["healthy_class_by_species"] = healthy_class_by_species
    state["disease_model"] = disease_model
    state["clip_model"] = clip_model
    state["clip_preprocess"] = clip_preprocess
    state["species_text_embeddings"] = species_text_embeddings

    yield
    state.clear()


app = FastAPI(title="BotanicaAI Plant Health Inference Service", version=MODEL_VERSION, lifespan=lifespan)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


# ---------------------------------------------------------------------------
# 4. Uç Noktalar (/health ve /analyze)
# ---------------------------------------------------------------------------
@app.get("/health")
def health_check():
    return {
        "status": "ok",
        "model_version": MODEL_VERSION,
        "pipeline": "Direct 3-view CLIP ViT-B/32 species + v1.3.0 320px disease burden decision",
        "device": str(state["device"]),
    }


@app.post("/analyze")
async def analyze_plant(
    file: UploadFile = File(...),
    known_species_id: Optional[int] = Form(default=None),
):
    raw_bytes = await file.read()
    pil_img = decode_uploaded_image(raw_bytes)
    device = state["device"]
    dis_size = state["dis_img_size"]
    species_list = state["species_list"]
    sp_to_indices = state["species_to_class_indices"]
    class_names = state["class_names"]

    w, h = pil_img.size
    cw, ch = int(w * 0.72), int(h * 0.72)
    center_crop = pil_img.crop(((w - cw) // 2, (h - ch) // 2, (w + cw) // 2, (h + ch) // 2))

    # 1) 3-Görünümlü CLIP Tür Tespiti (Tam kadraj + Ayna + Merkez odak)
    clip_pre = state["clip_preprocess"]
    clip_batch = torch.cat([
        clip_pre(pil_img).unsqueeze(0),
        clip_pre(ImageOps.mirror(pil_img)).unsqueeze(0),
        clip_pre(center_crop).unsqueeze(0),
    ], dim=0).to(device)

    with torch.no_grad():
        img_feats = state["clip_model"].encode_image(clip_batch)
        img_feats = img_feats / img_feats.norm(dim=-1, keepdim=True)
        img_feat = 0.30 * img_feats[0] + 0.30 * img_feats[1] + 0.40 * img_feats[2]
        img_feat = img_feat / img_feat.norm()

        sp_codes = [sp["species_code"] for sp in species_list]
        text_matrix = torch.stack([state["species_text_embeddings"][c] for c in sp_codes], dim=0)
        clip_logits = (img_feat @ text_matrix.T) / 0.025
        clip_probs_arr = torch.softmax(clip_logits, dim=0).cpu().numpy()

    species_probs: dict[str, float] = {
        sp_code: float(prob) for sp_code, prob in zip(sp_codes, clip_probs_arr)
    }

    # 2) Hastalık Uzmanı (v1.3.0 - 320px)
    t_full = preprocess_letterbox(pil_img, size=dis_size).unsqueeze(0).to(device)
    t_crop = preprocess_letterbox(center_crop, size=dis_size).unsqueeze(0).to(device)
    dis_batch = torch.cat([
        t_full,
        torch.flip(t_full, dims=[3]),
        t_crop,
        torch.flip(t_crop, dims=[3]),
    ], dim=0)

    with torch.no_grad():
        dis_logits_4 = (state["disease_model"](dis_batch) / DISEASE_TEMPERATURE).cpu().numpy()
        dis_logits = (
            0.225 * dis_logits_4[0]
            + 0.225 * dis_logits_4[1]
            + 0.275 * dis_logits_4[2]
            + 0.275 * dis_logits_4[3]
        )

    # 3) Tür içi koşullu hastalık olasılıklarını birleştir
    combined_probs_16 = np.zeros(len(class_names), dtype=np.float64)
    for sp in species_list:
        sp_code = sp["species_code"]
        idxs = sp_to_indices[sp_code]
        cond = intra_species_softmax(dis_logits, idxs)
        combined_probs_16[idxs] = species_probs[sp_code] * cond

    # 4) Hedef türü belirle (düşük CLIP güveninde ResNet50 geri bildirimi ile)
    if known_species_id is not None:
        matched = [sp for sp in species_list if int(sp["ai_class_index"]) == int(known_species_id)]
        if not matched:
            raise HTTPException(
                status_code=422,
                detail={"error_code": "INVALID_SPECIES_ID", "message": f"Geçersiz known_species_id: {known_species_id}"},
            )
        target_sp = matched[0]
    else:
        target_sp = resolve_target_species(
            species_list=species_list,
            species_probs=species_probs,
            combined_probs_16=combined_probs_16,
            sp_to_indices=sp_to_indices,
            class_names=class_names,
        )

    target_sp_code = target_sp["species_code"]
    target_sp_idx = int(target_sp["ai_class_index"])
    target_sp_conf = species_probs[target_sp_code]

    # Sarı kenarlı sağlıklı snake_plant (Laurentii) kalibrasyonu
    combined_probs_16 = calibrate_snake_plant_variegation(
        combined_probs_16, class_names, target_sp_code
    )

    # 5) Birincil teşhis (toplam hastalık yükü kontrollü), ikincil aday ve sağlık durumu bandı
    target_indices = sp_to_indices[target_sp_code]
    healthy_idx = state["healthy_class_by_species"][target_sp_code]
    healthy_prob = float(combined_probs_16[healthy_idx])

    disease_indices = [i for i in target_indices if i != healthy_idx]
    best_dis_idx = max(disease_indices, key=lambda i: float(combined_probs_16[i]))
    best_dis_prob = float(combined_probs_16[best_dis_idx])
    total_disease_prob = float(sum(combined_probs_16[i] for i in disease_indices))

    if best_dis_prob >= healthy_prob or total_disease_prob >= (healthy_prob * TOTAL_DISEASE_RATIO):
        best_cls_idx = best_dis_idx
    else:
        best_cls_idx = healthy_idx

    best_cls_name = class_names[best_cls_idx]
    best_cls_conf = float(combined_probs_16[best_cls_idx])
    condition_code = best_cls_name[len(target_sp_code) + 1 :]

    other_indices = [i for i in target_indices if i != best_cls_idx]
    second_cls_idx = max(other_indices, key=lambda i: float(combined_probs_16[i]))
    second_cls_name = class_names[second_cls_idx]
    second_cls_conf = float(combined_probs_16[second_cls_idx])
    second_condition_code = second_cls_name[len(target_sp_code) + 1 :]
    is_close_match = bool(best_cls_conf > 1e-12 and (second_cls_conf / best_cls_conf) >= CLOSE_MATCH_RATIO)

    if target_sp_conf > 1e-12:
        health_pct = int(round((healthy_prob / target_sp_conf) * 100))
    else:
        health_pct = 0
    health_pct = max(0, min(100, health_pct))

    if best_cls_idx == healthy_idx:
        health_status = "healthy" if (health_pct >= 70 and not is_close_match) else "attention_needed"
    else:
        health_status = "attention_needed" if (health_pct >= 45 or is_close_match) else "diseased"

    return {
        "species_code": target_sp_code,
        "ai_class_index": target_sp_idx,
        "species_confidence": round(target_sp_conf, 6),
        "health_percent": health_pct,
        "health_status": health_status,
        "secondary_condition": {
            "condition_code": second_condition_code,
            "class_code": second_cls_name,
            "confidence": round(second_cls_conf, 6),
            "is_close_match": is_close_match,
        },
        "model_version": MODEL_VERSION,
        "probabilities": {
            "species": {k: round(v, 6) for k, v in species_probs.items()},
            "classes": {class_names[i]: round(float(combined_probs_16[i]), 6) for i in range(len(class_names))},
            "predicted_class_id": int(best_cls_idx),
            "predicted_class_code": best_cls_name,
            "predicted_condition_code": condition_code,
            "predicted_class_confidence": round(best_cls_conf, 6),
        },
    }
