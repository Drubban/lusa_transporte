@echo off
REM Borra los archivos de la version anterior de la app (ya no se usan).
cd /d "%~dp0"
if exist "lib\core\constants\api_endpoints.dart" del "lib\core\constants\api_endpoints.dart"
if exist "lib\core\storage\database_helper.dart" del "lib\core\storage\database_helper.dart"
if exist "lib\core\utils\network_connectivity.dart" del "lib\core\utils\network_connectivity.dart"
if exist "lib\data\models\asignacion_model.dart" del "lib\data\models\asignacion_model.dart"
if exist "lib\data\models\documento_capacitacion_model.dart" del "lib\data\models\documento_capacitacion_model.dart"
if exist "lib\data\models\documento_mantenimiento_model.dart" del "lib\data\models\documento_mantenimiento_model.dart"
if exist "lib\data\models\movimiento_model.dart" del "lib\data\models\movimiento_model.dart"
if exist "lib\data\models\unidad_model.dart" del "lib\data\models\unidad_model.dart"
if exist "lib\data\repositories\AsignacionRepository.dart" del "lib\data\repositories\AsignacionRepository.dart"
if exist "lib\data\repositories\documento_capacitacion_repository.dart" del "lib\data\repositories\documento_capacitacion_repository.dart"
if exist "lib\data\repositories\documento_mantenimiento_repository.dart" del "lib\data\repositories\documento_mantenimiento_repository.dart"
if exist "lib\data\repositories\movimiento_repository.dart" del "lib\data\repositories\movimiento_repository.dart"
if exist "lib\presentation\screens\capacitacion_screen.dart" del "lib\presentation\screens\capacitacion_screen.dart"
if exist "lib\presentation\screens\historial_screen.dart" del "lib\presentation\screens\historial_screen.dart"
if exist "lib\presentation\screens\home_screen.dart" del "lib\presentation\screens\home_screen.dart"
if exist "lib\presentation\screens\login_screen.dart" del "lib\presentation\screens\login_screen.dart"
if exist "lib\presentation\screens\mantenimiento_screen.dart" del "lib\presentation\screens\mantenimiento_screen.dart"
if exist "lib\presentation\screens\movimiento_screen.dart" del "lib\presentation\screens\movimiento_screen.dart"
if exist "lib\presentation\screens\scanner_screen.dart" del "lib\presentation\screens\scanner_screen.dart"
if exist "lib\services\api_client.dart" del "lib\services\api_client.dart"
if exist "lib\services\api_service.dart" del "lib\services\api_service.dart"
if exist "lib\services\auth_service.dart" del "lib\services\auth_service.dart"
if exist "lib\services\sync_manager.dart" del "lib\services\sync_manager.dart"
if exist "lib\presentation\screens" rmdir "lib\presentation\screens" 2>nul
if exist "lib\presentation" rmdir "lib\presentation" 2>nul
if exist "lib\core\constants" rmdir "lib\core\constants" 2>nul
echo Listo. Ahora ejecuta: flutter pub get
pause
