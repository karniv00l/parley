import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

final logger = Logger(
  printer: SimplePrinter(printTime: !kDebugMode, colors: kDebugMode),
  filter: ProductionFilter(),
);
