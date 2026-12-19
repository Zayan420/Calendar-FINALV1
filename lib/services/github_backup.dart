// GitHub Gist ব্যাকআপ — Google Drive-এর বিকল্প। ব্যক্তিগত ব্যবহারের জন্য একটি "secret gist"-এ ডাটা রাখে।
// প্রয়োজন: GitHub-এ Settings → Developer settings → Personal access tokens → Fine-grained/Classic,
// অনুমতি শুধু "gist" (classic) বা "Gists: Read and write" (fine-grained) দিয়ে একটি টোকেন বানিয়ে এখানে বসাতে হবে।
import 'dart:convert';
import 'package:http/http.dart' as http;

const _fileName = 'my_calendar_backup.json';
const _desc = 'My Calendar — অ্যাপের ব্যাকআপ (গোপন গিস্ট)';

class GithubBackupService {
  Map<String, String> _headers(String token) => {
        'Authorization': 'Bearer $token',
        'Accept': 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28',
      };

  /// gistId খালি থাকলে নতুন গিস্ট বানায়, নইলে আপডেট করে। ফেরত দেয় gistId (ব্যর্থ হলে Exception)
  Future<String> upload(String token, String gistId, Map<String, dynamic> data) async {
    final body = jsonEncode({
      if (gistId.isEmpty) 'description': _desc,
      if (gistId.isEmpty) 'public': false,
      'files': {
        _fileName: {'content': jsonEncode(data)}
      },
    });
    final uri = gistId.isEmpty
        ? Uri.parse('https://api.github.com/gists')
        : Uri.parse('https://api.github.com/gists/$gistId');
    final r = gistId.isEmpty
        ? await http.post(uri, headers: _headers(token), body: body)
        : await http.patch(uri, headers: _headers(token), body: body);
    if (r.statusCode < 200 || r.statusCode >= 300) {
      throw Exception('GitHub ব্যাকআপ ব্যর্থ (${r.statusCode}): ${r.body}');
    }
    final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    return (j['id'] ?? gistId) as String;
  }

  Future<Map<String, dynamic>?> download(String token, String gistId) async {
    if (gistId.isEmpty) return null;
    final r = await http.get(Uri.parse('https://api.github.com/gists/$gistId'), headers: _headers(token));
    if (r.statusCode != 200) return null;
    final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    final f = (j['files'] as Map<String, dynamic>?)?[_fileName] as Map<String, dynamic>?;
    final content = f?['content'] as String?;
    if (content == null) return null;
    return jsonDecode(content) as Map<String, dynamic>;
  }
}

final githubBackup = GithubBackupService();
