import 'package:get_it/get_it.dart';
import '../network/dio_client.dart';
import '../network/websocket_client.dart';
import '../storage/storage_service.dart';
import '../../../features/auth/data/repositories/auth_repository.dart';
import '../../../features/chat/data/repositories/chat_repository.dart';

final sl = GetIt.instance;

Future<void> initServiceLocator() async {
  // --- Storage Service ---
  final storageService = StorageService();
  await storageService.init();
  sl.registerSingleton<StorageService>(storageService);

  // --- Network Clients ---
  sl.registerSingleton<DioClient>(DioClient(sl<StorageService>()));
  sl.registerSingleton<WebSocketClient>(WebSocketClient());

  // --- Repositories ---
  sl.registerSingleton<AuthRepository>(
    AuthRepository(sl<DioClient>(), sl<StorageService>()),
  );
  sl.registerSingleton<ChatRepository>(ChatRepository(sl<DioClient>()));
}
