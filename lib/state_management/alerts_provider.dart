import 'package:flutter/foundation.dart';
import '../screens/alerts_screen.dart'; // reuse AlertItem class

class AlertsProvider extends ChangeNotifier {
  final List<AlertItem> _items = [];
  List<AlertItem> get items => List.unmodifiable(_items);

  void addAlert(AlertItem item) {
    _items.add(item);
    notifyListeners();
  }

  void deleteAlert(String id) {
    _items.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  void markDuplicate(AlertItem original, AlertItem duplicate) {
    final idx = _items.indexWhere((e) => e.id == original.id);
    if (idx != -1) {
      _items[idx] = AlertItem(
        id: original.id,
        fileName: original.fileName,
        mime: original.mime,
        sizeBytes: original.sizeBytes,
        uploadedAt: original.uploadedAt,
        school: original.school,
        bytes: original.bytes,
        isDuplicate: true,
        duplicate: duplicate,
      );
      notifyListeners();
    }
  }
}
