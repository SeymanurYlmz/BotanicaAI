import 'dart:io';

import 'package:flutter/foundation.dart';

class AnalysisFlowController extends ChangeNotifier {
  int? environmentId;
  File? photo;

  void setEnvironment(int id) {
    environmentId = id;
    notifyListeners();
  }

  void setPhoto(File file) {
    photo = file;
    notifyListeners();
  }

  void reset() {
    environmentId = null;
    photo = null;
    notifyListeners();
  }
}
