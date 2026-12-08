import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api/api_client.dart';
import 'local/local_store.dart';
import 'repositories/kioku_repository.dart';

final localStoreProvider = Provider<LocalStore>((ref) => LocalStore());

final dioProvider = Provider<Dio>(
  (ref) => createKiokuDio(ref.watch(localStoreProvider)),
);

final kiokuRepositoryProvider = Provider<KiokuRepository>(
  (ref) => KiokuRepository(ref.watch(dioProvider), ref.watch(localStoreProvider)),
);
