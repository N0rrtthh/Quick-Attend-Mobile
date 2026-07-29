import '../database.dart';

class UploadTable extends SupabaseTable<UploadRow> {
  @override
  String get tableName => 'Upload';

  @override
  UploadRow createRow(Map<String, dynamic> data) => UploadRow(data);
}

class UploadRow extends SupabaseDataRow {
  UploadRow(Map<String, dynamic> data) : super(data);

  @override
  SupabaseTable get table => UploadTable();

  int get id => getField<int>('id')!;
  set id(int value) => setField<int>('id', value);

  String? get photoUrl => getField<String>('photo_url');
  set photoUrl(String? value) => setField<String>('photo_url', value);

  String? get userName => getField<String>('user_name');
  set userName(String? value) => setField<String>('user_name', value);
}
