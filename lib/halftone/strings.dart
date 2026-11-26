// Words of the Halftone additions that the app's translations (L10n, from upstream's ARB files) do not carry.
// Chinese and Japanese are written out; every other language falls back to English, as halftoneSettingsLabel does.
import 'package:material_ui/material_ui.dart';

class HalftoneStrings {
  final String _code;

  const HalftoneStrings._(this._code);

  static HalftoneStrings of(BuildContext context) =>
      HalftoneStrings._(Localizations.maybeLocaleOf(context)?.languageCode ?? 'en');

  /// For code without a context, such as tests.
  static const english = HalftoneStrings._('en');

  String _pick(String en, String zh, String ja) => switch (_code) { 'zh' => zh, 'ja' => ja, _ => en };

  // Feed
  String newPosts(int count) => _pick(
      count == 1 ? '1 new post' : '$count new posts', '$count 条新推文', '新しいポスト $count 件');
  String get backToTop => _pick('Back to top', '回到顶部', 'トップへ戻る');
  String get loading => _pick('Loading', '加载中', '読み込み中');
  String get noMorePosts => _pick('No more posts', '没有更多了', 'これ以上ありません');

  // Mute filter
  String get mutedTitle => _pick('Muted', '静音过滤', 'ミュート');
  String get mutedSubtitle =>
      _pick('Hide posts by word or account, on this device', '按关键词或账号隐藏推文，仅在本机生效', 'キーワードやアカウントで非表示（この端末のみ）');
  String get mutedWords => _pick('Words', '关键词', 'キーワード');
  String get mutedAccounts => _pick('Accounts', '账号', 'アカウント');
  String get mutedWordHint => _pick('Add a word or phrase', '添加关键词或短语', 'キーワードを追加');
  String get mutedAccountHint => _pick('Add @username', '添加 @用户名', '@ユーザー名を追加');
  String get add => _pick('Add', '添加', '追加');
  String get remove => _pick('Remove', '移除', '削除');
  String get mutedWordsEmpty => _pick('No muted words', '还没有静音关键词', 'ミュート中のキーワードはありません');
  String get mutedAccountsEmpty => _pick('No muted accounts', '还没有静音账号', 'ミュート中のアカウントはありません');
  String get mutedHowItWorks => _pick(
      'Words match anywhere in a post, ignoring case. Muted posts fold into one line in your feeds; tap it to show the post.',
      '关键词在推文全文中匹配，不区分大小写。被静音的推文在时间线里折叠成一行，点一下即可展开。',
      'キーワードは大文字小文字を区別せず本文全体で照合します。ミュートしたポストは1行に折りたたまれ、タップで表示できます。');
  String mutedPost(String reason) => _pick('Muted · $reason', '已静音 · $reason', 'ミュート中 · $reason');
  String get show => _pick('Show', '显示', '表示');
  String mutedCount(int count) => _pick('$count muted', '$count 项', '$count 件');
  String get none => _pick('None', '无', 'なし');

  // Media viewer
  String get saveImage => _pick('Save image', '保存图片', '画像を保存');
  String get shareImage => _pick('Share image', '分享图片', '画像を共有');
  String get copyImageLink => _pick('Copy image link', '复制图片链接', '画像のリンクをコピー');
  String get openInBrowser => _pick('Open in browser', '在浏览器中打开', 'ブラウザで開く');
  String get imageActions => _pick('Image', '图片', '画像');

  // Paper
  String get paperTexture => _pick('Paper grain', '纸张质感', '紙の質感');
  String get paperTextureHint =>
      _pick('A faint printed-paper grain over the app', '在界面上叠一层很淡的印刷纸纹理', 'アプリ全体にごく淡い紙の粒子を重ねる');

  // Dark mode schedule
  String get scheduled => _pick('Scheduled', '定时', 'スケジュール');
  String get darkFrom => _pick('Dark from', '深色开始', 'ダーク開始');
  String get darkUntil => _pick('Dark until', '深色结束', 'ダーク終了');
  String get darkScheduleHint =>
      _pick('Dark between these hours, light the rest of the day', '在这段时间内使用深色，其余时间浅色', 'この時間帯はダーク、それ以外はライト');

  // Reading
  String get lineHeight => _pick('Line spacing', '正文行距', '本文の行間');
  String get lineHeightHint => _pick('Spacing between the lines of posts', '推文正文的行间距', 'ポスト本文の行の間隔');
  String get compact => _pick('Compact', '紧凑', '狭い');
  String get standard => _pick('Standard', '标准', '標準');
  String get relaxed => _pick('Relaxed', '宽松', '広い');
  String get haptics => _pick('Haptic feedback', '触感反馈', '触覚フィードバック');
  String get hapticsHint =>
      _pick('A light tap when you like, save, switch tabs or toggle', '点赞、收藏、切换页签和开关时轻震一下', 'いいね・保存・タブ切替・切り替え時に軽く振動');

  // Round 9
  String get pullToRefresh => _pick('Pull to refresh', '下拉刷新', '引っ張って更新');
  String get releaseToRefresh => _pick('Release to refresh', '松开刷新', '離して更新');
  String get refreshing => _pick('Refreshing', '正在刷新', '更新中');
  String muteAuthor(String handle) => _pick('Mute @$handle', '静音 @$handle', '@$handle をミュート');
  String mutedAuthor(String handle) => _pick('Muted @$handle', '已静音 @$handle', '@$handle をミュートしました');
  String get undo => _pick('Undo', '撤销', '元に戻す');
  String get offlineTitle => _pick('No connection', '没有网络', '接続がありません');

  // Round 11
  String get refreshed => _pick('Refreshed', '已刷新', '更新しました');
}
