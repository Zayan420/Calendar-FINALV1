// AppState-এর appLang ফিল্ডে সরাসরি নির্ভরতা এড়াতে একটি সাধারণ গ্লোবাল রিডার (i18n.dart ব্যবহার করে)।
String Function() _resolver = () => 'bn';
set appLangResolver(String Function() r) => _resolver = r;
String get appLang => _resolver();
