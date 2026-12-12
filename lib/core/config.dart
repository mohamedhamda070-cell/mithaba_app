/// إعدادات الاتصال باللوحة (Supabase — مشروع مشترك، جداول بادئتها azkar_)
class AppConfig {
  static const String supabaseUrl = 'https://xusgsvqawxabvmqinlvo.supabase.co';
  static const String supabaseKey = 'sb_publishable_H6IGFl4elqSCYAixzEUn_Q_cDfPbORV';
  static bool get configured => supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty;
  static const String bannerTable = 'azkar_banners';
  static const String notifTable = 'azkar_notifications';
  static const String chatTable = 'azkar_chat_state';
  static const String devicesTable = 'azkar_devices';
  static const String fcmTable = 'azkar_fcm';
  static const String radioTable = 'azkar_radio';
  static const String tvTable = 'azkar_tv';
  static const String itemsTable = 'azkar_items';
  static const String soundRaw = 'azkar_notif';
  static const String channelId = 'azkar_push_v1';
}
