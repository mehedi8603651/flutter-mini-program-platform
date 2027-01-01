import 'package:flutter/foundation.dart';
import 'package:mini_program_contracts/mini_program_contracts.dart';
import 'compatibility_policy.dart';
import 'feature_flag_evaluator.dart';
import 'capability_registry.dart';
import 'manifest_loader.dart';
import 'mini_program_failure.dart';
import 'observability/sdk_logger.dart';
import 'cache/manifest_cache.dart';
import 'cache/screen_cache.dart';
import 'network/mini_program_source.dart';
import 'network/mini_program_source_exception.dart';

part 'discovery_runtime/cache.dart';
part 'discovery_runtime/messages.dart';
part 'discovery_runtime/models.dart';
part 'discovery_runtime/offline_fallback.dart';
part 'discovery_runtime/resolver.dart';
