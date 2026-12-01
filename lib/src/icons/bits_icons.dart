import 'bits_icon_types.dart';
import 'icons_comm_ai_pack.dart';
import 'icons_media_files_pack.dart';
import 'icons_status_commerce_pack.dart';
import 'icons_ui_pack.dart';

/// Central registry of all 60 hand-crafted, Lordicon-inspired animated vector
/// icons shipped with **Fake Bits**.
///
/// Usage:
/// ```dart
/// BitsIcon(
///   BitsIcons.bell,
///   size: 36,
///   style: BitsIconStyle.wiredOutline,
///   trigger: BitsIconTrigger.hover,
/// )
/// ```
abstract final class BitsIcons {
  // ── Interface & UI (15) ───────────────────────────────────────────────────
  static final BitsIconData home = bitsIconHome;
  static final BitsIconData search = bitsIconSearch;
  static final BitsIconData settings = bitsIconSettings;
  static final BitsIconData menu = bitsIconMenu;
  static final BitsIconData close = bitsIconClose;
  static final BitsIconData check = bitsIconCheck;
  static final BitsIconData plus = bitsIconPlus;
  static final BitsIconData trash = bitsIconTrash;
  static final BitsIconData edit = bitsIconEdit;
  static final BitsIconData copy = bitsIconCopy;
  static final BitsIconData filter = bitsIconFilter;
  static final BitsIconData sliders = bitsIconSliders;
  static final BitsIconData lock = bitsIconLock;
  static final BitsIconData unlock = bitsIconUnlock;
  static final BitsIconData eye = bitsIconEye;

  // ── AI & Developer (10) ───────────────────────────────────────────────────
  static final BitsIconData sparkles = bitsIconSparkles;
  static final BitsIconData bot = bitsIconBot;
  static final BitsIconData brain = bitsIconBrain;
  static final BitsIconData wand = bitsIconWand;
  static final BitsIconData cpu = bitsIconCpu;
  static final BitsIconData terminal = bitsIconTerminal;
  static final BitsIconData code = bitsIconCode;
  static final BitsIconData workflow = bitsIconWorkflow;
  static final BitsIconData zap = bitsIconZap;
  static final BitsIconData globe = bitsIconGlobe;

  // ── Communication (5) ─────────────────────────────────────────────────────
  static final BitsIconData bell = bitsIconBell;
  static final BitsIconData mail = bitsIconMail;
  static final BitsIconData send = bitsIconSend;
  static final BitsIconData chat = bitsIconChat;
  static final BitsIconData mic = bitsIconMic;

  // ── Media & Audio (6) ─────────────────────────────────────────────────────
  static final BitsIconData play = bitsIconPlay;
  static final BitsIconData pause = bitsIconPause;
  static final BitsIconData volume = bitsIconVolume;
  static final BitsIconData music = bitsIconMusic;
  static final BitsIconData camera = bitsIconCamera;
  static final BitsIconData image = bitsIconImage;

  // ── Files & Canvas (9) ────────────────────────────────────────────────────
  static final BitsIconData folder = bitsIconFolder;
  static final BitsIconData file = bitsIconFile;
  static final BitsIconData upload = bitsIconUpload;
  static final BitsIconData download = bitsIconDownload;
  static final BitsIconData cloud = bitsIconCloud;
  static final BitsIconData layers = bitsIconLayers;
  static final BitsIconData grid = bitsIconGrid;
  static final BitsIconData compass = bitsIconCompass;
  static final BitsIconData bookmark = bitsIconBookmark;

  // ── Status & Energy (9) ───────────────────────────────────────────────────
  static final BitsIconData heart = bitsIconHeart;
  static final BitsIconData star = bitsIconStar;
  static final BitsIconData flame = bitsIconFlame;
  static final BitsIconData rocket = bitsIconRocket;
  static final BitsIconData trophy = bitsIconTrophy;
  static final BitsIconData sun = bitsIconSun;
  static final BitsIconData moon = bitsIconMoon;
  static final BitsIconData shield = bitsIconShield;
  static final BitsIconData alert = bitsIconAlert;

  // ── Commerce & Time (6) ───────────────────────────────────────────────────
  static final BitsIconData info = bitsIconInfo;
  static final BitsIconData refresh = bitsIconRefresh;
  static final BitsIconData clock = bitsIconClock;
  static final BitsIconData calendar = bitsIconCalendar;
  static final BitsIconData cart = bitsIconCart;
  static final BitsIconData creditCard = bitsIconCreditCard;

  /// Complete ordered catalog of all 60 animated icons.
  static final List<BitsIconData> all = List<BitsIconData>.unmodifiable([
    ...uiIconsPack,
    ...commAiIconsPack,
    ...mediaFilesIconsPack,
    ...statusCommerceIconsPack,
  ]);

  /// Filters icons by semantic [category].
  static List<BitsIconData> byCategory(BitsIconCategory category) =>
      all.where((icon) => icon.category == category).toList(growable: false);

  /// Finds an icon by its slug [id], returning `null` if not found.
  static BitsIconData? byId(String id) {
    for (final icon in all) {
      if (icon.id == id) return icon;
    }
    return null;
  }
}
