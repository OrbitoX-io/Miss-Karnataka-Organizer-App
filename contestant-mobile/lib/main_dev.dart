import 'app/bootstrap.dart';
import 'core/config/app_environment.dart';

Future<void> main() => bootstrap(environmentOverride: AppEnvName.development);
