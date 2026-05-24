import 'package:drift/drift.dart';
// ignore: deprecated_member_use
import 'package:drift/web.dart';

DatabaseConnection openConnection() {
  return DatabaseConnection(WebDatabase('blast_local'));
}
