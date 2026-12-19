// Google Drive (appDataFolder) ব্যাকআপ — লুকানো ফোল্ডার, শুধু এই অ্যাপ দেখতে পায়।
import 'dart:convert';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;

const _fileName = 'my_calendar_backup.json';

class _AuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _inner = http.Client();
  _AuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _inner.send(request);
  }
}

class BackupService {
  final GoogleSignIn _gsi = GoogleSignIn(scopes: [drive.DriveApi.driveAppdataScope]);

  String? get email => _gsi.currentUser?.email;

  Future<String?> signIn() async {
    final acc = _gsi.currentUser ?? await _gsi.signInSilently() ?? await _gsi.signIn();
    return acc?.email;
  }

  Future<void> signOut() => _gsi.signOut();

  Future<drive.DriveApi> _api() async {
    final acc = _gsi.currentUser ?? await _gsi.signInSilently() ?? await _gsi.signIn();
    if (acc == null) throw Exception('সাইন-ইন বাতিল হয়েছে');
    return drive.DriveApi(_AuthClient(await acc.authHeaders));
  }

  Future<String?> _findId(drive.DriveApi api) async {
    final r = await api.files.list(
      spaces: 'appDataFolder',
      q: "name = '$_fileName'",
      $fields: 'files(id,name,modifiedTime)',
    );
    final f = r.files;
    return (f == null || f.isEmpty) ? null : f.first.id;
  }

  Future<void> upload(Map<String, dynamic> data) async {
    final api = await _api();
    final bytes = utf8.encode(jsonEncode(data));
    final media = drive.Media(Stream.value(bytes), bytes.length);
    final id = await _findId(api);
    if (id == null) {
      await api.files.create(
        drive.File()
          ..name = _fileName
          ..parents = ['appDataFolder'],
        uploadMedia: media,
      );
    } else {
      await api.files.update(drive.File(), id, uploadMedia: media);
    }
  }

  /// ব্যাকআপ না থাকলে null
  Future<Map<String, dynamic>?> download() async {
    final api = await _api();
    final id = await _findId(api);
    if (id == null) return null;
    final media = await api.files.get(id,
        downloadOptions: drive.DownloadOptions.fullMedia) as drive.Media;
    final bytes = <int>[];
    await for (final c in media.stream) {
      bytes.addAll(c);
    }
    return jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
  }
}

final backup = BackupService();
