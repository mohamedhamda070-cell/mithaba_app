import 'package:flutter/material.dart';

import 'app.dart';
import 'core/app_controller.dart';
import 'services/notifications_service.dart';
import 'services/push_service.dart';
import 'services/remote_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  AppController.instance.init();
  RemoteService.refreshBanner();
  RemoteService.refreshChatState();
  NotificationsService.startPushPolling();
  PushService.init();
  runApp(const MithabaApp());
}
