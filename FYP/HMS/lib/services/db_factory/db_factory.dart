// Conditional import based on the platform
// default: db_factory_stub.dart
// dart.library.io: db_factory_native.dart
// dart.library.html: db_factory_web.dart

export 'db_factory_stub.dart'
    if (dart.library.io) 'db_factory_native.dart'
    if (dart.library.html) 'db_factory_web.dart';
