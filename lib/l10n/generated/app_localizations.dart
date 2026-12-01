// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('es')];

  /// No description provided for @appTitle.
  ///
  /// In es, this message translates to:
  /// **'SSH-VaultTerm'**
  String get appTitle;

  /// No description provided for @commonCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get commonCancel;

  /// No description provided for @commonClose.
  ///
  /// In es, this message translates to:
  /// **'Cerrar'**
  String get commonClose;

  /// No description provided for @commonRetry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get commonRetry;

  /// No description provided for @firstRunTitle.
  ///
  /// In es, this message translates to:
  /// **'Crea tu primer perfil'**
  String get firstRunTitle;

  /// No description provided for @firstRunSubtitle.
  ///
  /// In es, this message translates to:
  /// **'La contraseña del perfil protege el acceso a la aplicación. No se puede recuperar: si la olvidas, los datos del perfil quedan inaccesibles.'**
  String get firstRunSubtitle;

  /// No description provided for @profileNameLabel.
  ///
  /// In es, this message translates to:
  /// **'Nombre del perfil'**
  String get profileNameLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In es, this message translates to:
  /// **'Contraseña'**
  String get passwordLabel;

  /// No description provided for @passwordConfirmLabel.
  ///
  /// In es, this message translates to:
  /// **'Confirmar contraseña'**
  String get passwordConfirmLabel;

  /// No description provided for @createProfileAction.
  ///
  /// In es, this message translates to:
  /// **'Crear perfil'**
  String get createProfileAction;

  /// No description provided for @passwordMinLengthHint.
  ///
  /// In es, this message translates to:
  /// **'Mínimo {min} caracteres.'**
  String passwordMinLengthHint(int min);

  /// No description provided for @lockTitle.
  ///
  /// In es, this message translates to:
  /// **'Desbloquear perfil'**
  String get lockTitle;

  /// No description provided for @lockSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Introduce la contraseña de {profile} para continuar.'**
  String lockSubtitle(String profile);

  /// No description provided for @unlockAction.
  ///
  /// In es, this message translates to:
  /// **'Desbloquear'**
  String get unlockAction;

  /// No description provided for @confirmAction.
  ///
  /// In es, this message translates to:
  /// **'Confirmar'**
  String get confirmAction;

  /// No description provided for @confirmPasswordTitle.
  ///
  /// In es, this message translates to:
  /// **'Confirma tu contraseña'**
  String get confirmPasswordTitle;

  /// No description provided for @confirmPasswordBody.
  ///
  /// In es, this message translates to:
  /// **'El perfil pide tu contraseña para continuar.'**
  String get confirmPasswordBody;

  /// No description provided for @exportPasswordBody.
  ///
  /// In es, this message translates to:
  /// **'Introduce la contraseña del perfil para leer los secretos y crear el archivo.'**
  String get exportPasswordBody;

  /// No description provided for @switchProfileAction.
  ///
  /// In es, this message translates to:
  /// **'Cambiar de perfil'**
  String get switchProfileAction;

  /// No description provided for @profileSwitcherTitle.
  ///
  /// In es, this message translates to:
  /// **'Elige un perfil'**
  String get profileSwitcherTitle;

  /// No description provided for @homeTitle.
  ///
  /// In es, this message translates to:
  /// **'Sesión desbloqueada'**
  String get homeTitle;

  /// No description provided for @lockSessionAction.
  ///
  /// In es, this message translates to:
  /// **'Bloquear sesión'**
  String get lockSessionAction;

  /// No description provided for @signOutAction.
  ///
  /// In es, this message translates to:
  /// **'Cerrar sesión'**
  String get signOutAction;

  /// No description provided for @collectionsSection.
  ///
  /// In es, this message translates to:
  /// **'Colecciones'**
  String get collectionsSection;

  /// No description provided for @favoritesSection.
  ///
  /// In es, this message translates to:
  /// **'Favoritos'**
  String get favoritesSection;

  /// No description provided for @connectionsSection.
  ///
  /// In es, this message translates to:
  /// **'Conexiones'**
  String get connectionsSection;

  /// No description provided for @emptyCollectionsMessage.
  ///
  /// In es, this message translates to:
  /// **'Este perfil todavía no tiene colecciones.'**
  String get emptyCollectionsMessage;

  /// No description provided for @emptyConnectionsMessage.
  ///
  /// In es, this message translates to:
  /// **'Este perfil todavía no tiene conexiones.'**
  String get emptyConnectionsMessage;

  /// No description provided for @connectionCountLabel.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Sin conexiones} =1{1 conexión} other{{count} conexiones}}'**
  String connectionCountLabel(int count);

  /// No description provided for @settingsAction.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get settingsAction;

  /// No description provided for @errorInvalidCredentials.
  ///
  /// In es, this message translates to:
  /// **'Contraseña incorrecta.'**
  String get errorInvalidCredentials;

  /// No description provided for @errorAccountLocked.
  ///
  /// In es, this message translates to:
  /// **'Demasiados intentos fallidos. Vuelve a intentarlo en {seconds} segundos.'**
  String errorAccountLocked(int seconds);

  /// No description provided for @errorPasswordMismatch.
  ///
  /// In es, this message translates to:
  /// **'Las contraseñas no coinciden.'**
  String get errorPasswordMismatch;

  /// No description provided for @errorPasswordTooShort.
  ///
  /// In es, this message translates to:
  /// **'La contraseña debe tener al menos {min} caracteres.'**
  String errorPasswordTooShort(int min);

  /// No description provided for @errorProfileNameEmpty.
  ///
  /// In es, this message translates to:
  /// **'Escribe un nombre para el perfil.'**
  String get errorProfileNameEmpty;

  /// No description provided for @errorProfileNameTaken.
  ///
  /// In es, this message translates to:
  /// **'Ya existe un perfil con ese nombre.'**
  String get errorProfileNameTaken;

  /// No description provided for @errorValidation.
  ///
  /// In es, this message translates to:
  /// **'Revisa los datos introducidos.'**
  String get errorValidation;

  /// No description provided for @errorConflict.
  ///
  /// In es, this message translates to:
  /// **'Ese elemento ya existe.'**
  String get errorConflict;

  /// No description provided for @errorSecureStorageUnavailable.
  ///
  /// In es, this message translates to:
  /// **'El almacén seguro del sistema no está disponible. Sin él no se pueden guardar secretos y la aplicación no puede continuar.'**
  String get errorSecureStorageUnavailable;

  /// No description provided for @errorDatabaseFailure.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir la base de datos cifrada del perfil.'**
  String get errorDatabaseFailure;

  /// No description provided for @errorDatabaseKeyMismatch.
  ///
  /// In es, this message translates to:
  /// **'La clave guardada no corresponde a estos datos cifrados. Si no necesitas recuperarlos, restablece la aplicación.'**
  String get errorDatabaseKeyMismatch;

  /// No description provided for @errorDatabaseKeyOrphan.
  ///
  /// In es, this message translates to:
  /// **'Hay una clave guardada sin base de datos asociada. Restablece la aplicación para empezar de cero.'**
  String get errorDatabaseKeyOrphan;

  /// No description provided for @errorHostKeyRejected.
  ///
  /// In es, this message translates to:
  /// **'No has aceptado la huella del servidor. La conexión se ha cancelado.'**
  String get errorHostKeyRejected;

  /// No description provided for @errorHostKeyChanged.
  ///
  /// In es, this message translates to:
  /// **'La huella del servidor ha cambiado desde la última conexión. La conexión se ha bloqueado para protegerte. Si el cambio es legítimo, borra la huella guardada para ese servidor y vuelve a conectar.'**
  String get errorHostKeyChanged;

  /// No description provided for @errorAuthFailed.
  ///
  /// In es, this message translates to:
  /// **'El servidor rechazó las credenciales. Comprueba el usuario y el método de acceso.'**
  String get errorAuthFailed;

  /// No description provided for @errorNetworkUnreachable.
  ///
  /// In es, this message translates to:
  /// **'No se pudo alcanzar el servidor. Comprueba el host, el puerto y tu red.'**
  String get errorNetworkUnreachable;

  /// No description provided for @errorConnectionTimeout.
  ///
  /// In es, this message translates to:
  /// **'El servidor no respondió a tiempo.'**
  String get errorConnectionTimeout;

  /// No description provided for @errorConnectionFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo establecer la conexión SSH.'**
  String get errorConnectionFailed;

  /// No description provided for @errorConnectionLost.
  ///
  /// In es, this message translates to:
  /// **'La conexión con el servidor se interrumpió inesperadamente.'**
  String get errorConnectionLost;

  /// No description provided for @errorCredentialMissing.
  ///
  /// In es, this message translates to:
  /// **'Esta conexión no tiene credenciales guardadas. Edita la conexión y vuelve a introducirlas.'**
  String get errorCredentialMissing;

  /// No description provided for @errorPrivateKeyInvalid.
  ///
  /// In es, this message translates to:
  /// **'La llave privada no es válida o está dañada.'**
  String get errorPrivateKeyInvalid;

  /// No description provided for @errorPrivateKeyPassphraseRequired.
  ///
  /// In es, this message translates to:
  /// **'Esta llave privada está protegida con una frase de contraseña.'**
  String get errorPrivateKeyPassphraseRequired;

  /// No description provided for @errorPrivateKeyPassphraseInvalid.
  ///
  /// In es, this message translates to:
  /// **'La frase de contraseña de la llave no es correcta.'**
  String get errorPrivateKeyPassphraseInvalid;

  /// No description provided for @errorPrivateKeyUnsupportedFormat.
  ///
  /// In es, this message translates to:
  /// **'Formato de llave no soportado. Se admiten llaves OpenSSH, RSA PKCS#1 y EC SEC1.'**
  String get errorPrivateKeyUnsupportedFormat;

  /// No description provided for @errorSftpPermissionDenied.
  ///
  /// In es, this message translates to:
  /// **'El servidor denegó el permiso para esa operación.'**
  String get errorSftpPermissionDenied;

  /// No description provided for @errorSftpNotFound.
  ///
  /// In es, this message translates to:
  /// **'La ruta remota no existe o ya no está disponible.'**
  String get errorSftpNotFound;

  /// No description provided for @errorSftpFailure.
  ///
  /// In es, this message translates to:
  /// **'El servidor rechazó la operación de archivos.'**
  String get errorSftpFailure;

  /// No description provided for @errorTransferCancelled.
  ///
  /// In es, this message translates to:
  /// **'Transferencia cancelada.'**
  String get errorTransferCancelled;

  /// No description provided for @errorTransferFailed.
  ///
  /// In es, this message translates to:
  /// **'La transferencia falló.'**
  String get errorTransferFailed;

  /// No description provided for @errorBackupInvalid.
  ///
  /// In es, this message translates to:
  /// **'El archivo de respaldo no es válido o está incompleto.'**
  String get errorBackupInvalid;

  /// No description provided for @errorBackupVersionUnsupported.
  ///
  /// In es, this message translates to:
  /// **'Este respaldo se creó con una versión más reciente de la aplicación.'**
  String get errorBackupVersionUnsupported;

  /// No description provided for @errorBackupReadFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo leer el archivo de respaldo.'**
  String get errorBackupReadFailed;

  /// No description provided for @errorBackupWriteFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo escribir el archivo de respaldo.'**
  String get errorBackupWriteFailed;

  /// No description provided for @sftpEmptyFolder.
  ///
  /// In es, this message translates to:
  /// **'Esta carpeta está vacía.'**
  String get sftpEmptyFolder;

  /// No description provided for @sftpNewFolderTitle.
  ///
  /// In es, this message translates to:
  /// **'Nueva carpeta'**
  String get sftpNewFolderTitle;

  /// No description provided for @folderNameLabel.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la carpeta'**
  String get folderNameLabel;

  /// No description provided for @uploadAction.
  ///
  /// In es, this message translates to:
  /// **'Subir archivos'**
  String get uploadAction;

  /// No description provided for @downloadAction.
  ///
  /// In es, this message translates to:
  /// **'Descargar'**
  String get downloadAction;

  /// No description provided for @showHiddenAction.
  ///
  /// In es, this message translates to:
  /// **'Mostrar archivos ocultos'**
  String get showHiddenAction;

  /// No description provided for @hideHiddenAction.
  ///
  /// In es, this message translates to:
  /// **'Ocultar archivos ocultos'**
  String get hideHiddenAction;

  /// No description provided for @transferQueueTitle.
  ///
  /// In es, this message translates to:
  /// **'Transferencias'**
  String get transferQueueTitle;

  /// No description provided for @transferUploadLabel.
  ///
  /// In es, this message translates to:
  /// **'Subida'**
  String get transferUploadLabel;

  /// No description provided for @transferDownloadLabel.
  ///
  /// In es, this message translates to:
  /// **'Descarga'**
  String get transferDownloadLabel;

  /// No description provided for @transferPending.
  ///
  /// In es, this message translates to:
  /// **'Pendiente'**
  String get transferPending;

  /// No description provided for @transferRunning.
  ///
  /// In es, this message translates to:
  /// **'En curso'**
  String get transferRunning;

  /// No description provided for @transferCompleted.
  ///
  /// In es, this message translates to:
  /// **'Finalizada'**
  String get transferCompleted;

  /// No description provided for @transferFailed.
  ///
  /// In es, this message translates to:
  /// **'Fallida'**
  String get transferFailed;

  /// No description provided for @transferCancelled.
  ///
  /// In es, this message translates to:
  /// **'Cancelada'**
  String get transferCancelled;

  /// No description provided for @cancelAction.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get cancelAction;

  /// No description provided for @renameTitle.
  ///
  /// In es, this message translates to:
  /// **'Renombrar'**
  String get renameTitle;

  /// No description provided for @newNameLabel.
  ///
  /// In es, this message translates to:
  /// **'Nuevo nombre'**
  String get newNameLabel;

  /// No description provided for @sftpOpenFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir el explorador de archivos del servidor.'**
  String get sftpOpenFailed;

  /// No description provided for @sftpChooseFolderFirst.
  ///
  /// In es, this message translates to:
  /// **'Elige una carpeta de destino.'**
  String get sftpChooseFolderFirst;

  /// No description provided for @sftpFolderCreated.
  ///
  /// In es, this message translates to:
  /// **'Carpeta creada.'**
  String get sftpFolderCreated;

  /// No description provided for @sftpRenamed.
  ///
  /// In es, this message translates to:
  /// **'Elemento renombrado.'**
  String get sftpRenamed;

  /// No description provided for @sftpDeleted.
  ///
  /// In es, this message translates to:
  /// **'Elemento eliminado.'**
  String get sftpDeleted;

  /// No description provided for @sftpUploadStarted.
  ///
  /// In es, this message translates to:
  /// **'Subida en curso.'**
  String get sftpUploadStarted;

  /// No description provided for @sftpDownloadStarted.
  ///
  /// In es, this message translates to:
  /// **'Descarga en curso.'**
  String get sftpDownloadStarted;

  /// No description provided for @sftpEditTitle.
  ///
  /// In es, this message translates to:
  /// **'Editar {name}'**
  String sftpEditTitle(String name);

  /// No description provided for @sftpEditSaved.
  ///
  /// In es, this message translates to:
  /// **'Archivo guardado.'**
  String get sftpEditSaved;

  /// No description provided for @sftpEditTooLarge.
  ///
  /// In es, this message translates to:
  /// **'El archivo es demasiado grande para editarlo aquí (máximo 1 MB).'**
  String get sftpEditTooLarge;

  /// No description provided for @sftpEditBinary.
  ///
  /// In es, this message translates to:
  /// **'No se puede mostrar este archivo como texto.'**
  String get sftpEditBinary;

  /// No description provided for @advancedSection.
  ///
  /// In es, this message translates to:
  /// **'Avanzado'**
  String get advancedSection;

  /// No description provided for @storageStatusAction.
  ///
  /// In es, this message translates to:
  /// **'Estado del almacenamiento'**
  String get storageStatusAction;

  /// No description provided for @storageStatusTitle.
  ///
  /// In es, this message translates to:
  /// **'Estado del almacenamiento'**
  String get storageStatusTitle;

  /// No description provided for @storageCatalogLabel.
  ///
  /// In es, this message translates to:
  /// **'Catálogo cifrado'**
  String get storageCatalogLabel;

  /// No description provided for @storageCatalogOk.
  ///
  /// In es, this message translates to:
  /// **'abre correctamente'**
  String get storageCatalogOk;

  /// No description provided for @storageCatalogKeyMissing.
  ///
  /// In es, this message translates to:
  /// **'clave ausente'**
  String get storageCatalogKeyMissing;

  /// No description provided for @storageCatalogError.
  ///
  /// In es, this message translates to:
  /// **'error: {code}'**
  String storageCatalogError(String code);

  /// No description provided for @storageProfileLabel.
  ///
  /// In es, this message translates to:
  /// **'{id} · archivo {file} · clave {key} · {state}'**
  String storageProfileLabel(String id, String file, String key, String state);

  /// No description provided for @storagePresent.
  ///
  /// In es, this message translates to:
  /// **'sí'**
  String get storagePresent;

  /// No description provided for @storageAbsent.
  ///
  /// In es, this message translates to:
  /// **'no'**
  String get storageAbsent;

  /// No description provided for @storagePendingReset.
  ///
  /// In es, this message translates to:
  /// **'Hay un restablecimiento pendiente; se completará al reiniciar.'**
  String get storagePendingReset;

  /// No description provided for @storageLegacy.
  ///
  /// In es, this message translates to:
  /// **'Se detectaron datos antiguos en Roaming. No se abren; usa Restablecer para limpiarlos.'**
  String get storageLegacy;

  /// No description provided for @resetApplicationAction.
  ///
  /// In es, this message translates to:
  /// **'Restablecer la aplicación'**
  String get resetApplicationAction;

  /// No description provided for @resetWarningTitle.
  ///
  /// In es, this message translates to:
  /// **'Restablecer la aplicación'**
  String get resetWarningTitle;

  /// No description provided for @resetWarningBody.
  ///
  /// In es, this message translates to:
  /// **'Se borrarán TODOS los perfiles, conexiones, credenciales, huellas y las claves de las bases de datos. La aplicación volverá a mostrarse como recién instalada. Esta acción no se puede deshacer.'**
  String get resetWarningBody;

  /// No description provided for @resetTypeWord.
  ///
  /// In es, this message translates to:
  /// **'Escribe RESTABLECER para continuar'**
  String get resetTypeWord;

  /// No description provided for @resetWord.
  ///
  /// In es, this message translates to:
  /// **'RESTABLECER'**
  String get resetWord;

  /// No description provided for @resetConfirmAction.
  ///
  /// In es, this message translates to:
  /// **'Restablecer'**
  String get resetConfirmAction;

  /// No description provided for @resetFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo restablecer por completo. Cierra la aplicación y vuelve a abrirla; si el problema continúa, usa tool/reset_dev_data.ps1.'**
  String get resetFailed;

  /// No description provided for @backupSection.
  ///
  /// In es, this message translates to:
  /// **'Respaldos'**
  String get backupSection;

  /// No description provided for @exportBackupAction.
  ///
  /// In es, this message translates to:
  /// **'Exportar respaldo'**
  String get exportBackupAction;

  /// No description provided for @importBackupAction.
  ///
  /// In es, this message translates to:
  /// **'Importar respaldo'**
  String get importBackupAction;

  /// No description provided for @exportWarningTitle.
  ///
  /// In es, this message translates to:
  /// **'Advertencia de seguridad'**
  String get exportWarningTitle;

  /// No description provided for @exportWarningBody.
  ///
  /// In es, this message translates to:
  /// **'ADVERTENCIA DE SEGURIDAD. El archivo de respaldo contendrá información sensible, incluidas contraseñas SSH, llaves privadas y frases de contraseña. El archivo JSON NO estará cifrado ni protegido por la aplicación. Cualquier persona con acceso al archivo podría conectarse a tus servidores. Guárdalo en un lugar seguro y no lo compartas. Además incluye el verificador de la contraseña de perfil, que podría someterse a fuerza bruta.'**
  String get exportWarningBody;

  /// No description provided for @exportConfirmAction.
  ///
  /// In es, this message translates to:
  /// **'Entiendo los riesgos y quiero exportar'**
  String get exportConfirmAction;

  /// No description provided for @exportDone.
  ///
  /// In es, this message translates to:
  /// **'Respaldo exportado.'**
  String get exportDone;

  /// No description provided for @exportFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo exportar el respaldo.'**
  String get exportFailed;

  /// No description provided for @importTitle.
  ///
  /// In es, this message translates to:
  /// **'Importar respaldo'**
  String get importTitle;

  /// No description provided for @importSummary.
  ///
  /// In es, this message translates to:
  /// **'{profiles} perfiles · {connections} conexiones · {credentials} credenciales'**
  String importSummary(int profiles, int connections, int credentials);

  /// No description provided for @importModeMerge.
  ///
  /// In es, this message translates to:
  /// **'Fusionar'**
  String get importModeMerge;

  /// No description provided for @importModeMergeHelp.
  ///
  /// In es, this message translates to:
  /// **'Crea lo que falta y actualiza por identificador. Conserva los datos locales que no estén en el respaldo.'**
  String get importModeMergeHelp;

  /// No description provided for @importModeReplaceProfile.
  ///
  /// In es, this message translates to:
  /// **'Reemplazar un perfil'**
  String get importModeReplaceProfile;

  /// No description provided for @importModeReplaceAll.
  ///
  /// In es, this message translates to:
  /// **'Reemplazar todos'**
  String get importModeReplaceAll;

  /// No description provided for @importReplaceWarning.
  ///
  /// In es, this message translates to:
  /// **'Se borrarán los perfiles actuales antes de importar. La sesión se bloqueará.'**
  String get importReplaceWarning;

  /// No description provided for @importTargetProfile.
  ///
  /// In es, this message translates to:
  /// **'Perfil a reemplazar'**
  String get importTargetProfile;

  /// No description provided for @importConfirmAction.
  ///
  /// In es, this message translates to:
  /// **'Importar'**
  String get importConfirmAction;

  /// No description provided for @importDone.
  ///
  /// In es, this message translates to:
  /// **'Respaldo importado.'**
  String get importDone;

  /// No description provided for @importFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo importar el respaldo. No se ha cambiado nada.'**
  String get importFailed;

  /// No description provided for @connectionTypeLabel.
  ///
  /// In es, this message translates to:
  /// **'Tipo de conexión'**
  String get connectionTypeLabel;

  /// No description provided for @connectionTypeSsh.
  ///
  /// In es, this message translates to:
  /// **'SSH · terminal'**
  String get connectionTypeSsh;

  /// No description provided for @connectionTypeSftp.
  ///
  /// In es, this message translates to:
  /// **'SFTP · archivos'**
  String get connectionTypeSftp;

  /// No description provided for @refreshAction.
  ///
  /// In es, this message translates to:
  /// **'Refrescar'**
  String get refreshAction;

  /// No description provided for @backAction.
  ///
  /// In es, this message translates to:
  /// **'Atrás'**
  String get backAction;

  /// No description provided for @forwardAction.
  ///
  /// In es, this message translates to:
  /// **'Adelante'**
  String get forwardAction;

  /// No description provided for @upOneLevelAction.
  ///
  /// In es, this message translates to:
  /// **'Subir un nivel'**
  String get upOneLevelAction;

  /// No description provided for @moreActions.
  ///
  /// In es, this message translates to:
  /// **'Más acciones'**
  String get moreActions;

  /// No description provided for @sessionEndedTitle.
  ///
  /// In es, this message translates to:
  /// **'Sesión finalizada'**
  String get sessionEndedTitle;

  /// No description provided for @sessionEndedBody.
  ///
  /// In es, this message translates to:
  /// **'El shell remoto ha terminado. Puedes reconectar o cerrar la sesión.'**
  String get sessionEndedBody;

  /// No description provided for @sessionEndedUnexpected.
  ///
  /// In es, this message translates to:
  /// **'La conexión se interrumpió de forma inesperada.'**
  String get sessionEndedUnexpected;

  /// No description provided for @closeWorkspaceAction.
  ///
  /// In es, this message translates to:
  /// **'Cerrar sesión'**
  String get closeWorkspaceAction;

  /// No description provided for @connectionStatusConnected.
  ///
  /// In es, this message translates to:
  /// **'Conectado'**
  String get connectionStatusConnected;

  /// No description provided for @connectionStatusConnecting.
  ///
  /// In es, this message translates to:
  /// **'Conectando…'**
  String get connectionStatusConnecting;

  /// No description provided for @connectionStatusDisconnected.
  ///
  /// In es, this message translates to:
  /// **'Desconectado'**
  String get connectionStatusDisconnected;

  /// No description provided for @connectionStatusFailed.
  ///
  /// In es, this message translates to:
  /// **'Error de conexión'**
  String get connectionStatusFailed;

  /// No description provided for @newConnectionAction.
  ///
  /// In es, this message translates to:
  /// **'Nueva conexión'**
  String get newConnectionAction;

  /// No description provided for @newCollectionAction.
  ///
  /// In es, this message translates to:
  /// **'Nueva colección'**
  String get newCollectionAction;

  /// No description provided for @editAction.
  ///
  /// In es, this message translates to:
  /// **'Editar'**
  String get editAction;

  /// No description provided for @deleteAction.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get deleteAction;

  /// No description provided for @renameAction.
  ///
  /// In es, this message translates to:
  /// **'Renombrar'**
  String get renameAction;

  /// No description provided for @moveUpAction.
  ///
  /// In es, this message translates to:
  /// **'Subir'**
  String get moveUpAction;

  /// No description provided for @moveDownAction.
  ///
  /// In es, this message translates to:
  /// **'Bajar'**
  String get moveDownAction;

  /// No description provided for @addToFavoritesAction.
  ///
  /// In es, this message translates to:
  /// **'Añadir a favoritos'**
  String get addToFavoritesAction;

  /// No description provided for @removeFromFavoritesAction.
  ///
  /// In es, this message translates to:
  /// **'Quitar de favoritos'**
  String get removeFromFavoritesAction;

  /// No description provided for @emptySidebarHint.
  ///
  /// In es, this message translates to:
  /// **'Crea una colección y añade tu primer servidor.'**
  String get emptySidebarHint;

  /// No description provided for @sidebarServersSection.
  ///
  /// In es, this message translates to:
  /// **'Servidores'**
  String get sidebarServersSection;

  /// No description provided for @connectionFormNewTitle.
  ///
  /// In es, this message translates to:
  /// **'Nueva conexión'**
  String get connectionFormNewTitle;

  /// No description provided for @connectionFormEditTitle.
  ///
  /// In es, this message translates to:
  /// **'Editar conexión'**
  String get connectionFormEditTitle;

  /// No description provided for @connectionNameLabel.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get connectionNameLabel;

  /// No description provided for @connectionHostLabel.
  ///
  /// In es, this message translates to:
  /// **'Host o IP'**
  String get connectionHostLabel;

  /// No description provided for @connectionPortLabel.
  ///
  /// In es, this message translates to:
  /// **'Puerto'**
  String get connectionPortLabel;

  /// No description provided for @connectionUserLabel.
  ///
  /// In es, this message translates to:
  /// **'Usuario'**
  String get connectionUserLabel;

  /// No description provided for @authMethodLabel.
  ///
  /// In es, this message translates to:
  /// **'Método de acceso'**
  String get authMethodLabel;

  /// No description provided for @authPasswordLabel.
  ///
  /// In es, this message translates to:
  /// **'Contraseña'**
  String get authPasswordLabel;

  /// No description provided for @authPrivateKeyLabel.
  ///
  /// In es, this message translates to:
  /// **'Llave privada'**
  String get authPrivateKeyLabel;

  /// No description provided for @privateKeyImportAction.
  ///
  /// In es, this message translates to:
  /// **'Importar llave…'**
  String get privateKeyImportAction;

  /// No description provided for @privateKeyLoaded.
  ///
  /// In es, this message translates to:
  /// **'Llave {type} cargada.'**
  String privateKeyLoaded(String type);

  /// No description provided for @privateKeyLoadedEncrypted.
  ///
  /// In es, this message translates to:
  /// **'Llave {type} cifrada cargada.'**
  String privateKeyLoadedEncrypted(String type);

  /// No description provided for @passphraseLabel.
  ///
  /// In es, this message translates to:
  /// **'Frase de contraseña de la llave'**
  String get passphraseLabel;

  /// No description provided for @passphraseOptionalHint.
  ///
  /// In es, this message translates to:
  /// **'Déjala vacía si la llave no está protegida.'**
  String get passphraseOptionalHint;

  /// No description provided for @descriptionLabel.
  ///
  /// In es, this message translates to:
  /// **'Descripción'**
  String get descriptionLabel;

  /// No description provided for @collectionLabel.
  ///
  /// In es, this message translates to:
  /// **'Colección'**
  String get collectionLabel;

  /// No description provided for @noCollectionOption.
  ///
  /// In es, this message translates to:
  /// **'Sin colección'**
  String get noCollectionOption;

  /// No description provided for @favoriteLabel.
  ///
  /// In es, this message translates to:
  /// **'Favorito'**
  String get favoriteLabel;

  /// No description provided for @saveAction.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get saveAction;

  /// No description provided for @passwordKeepHint.
  ///
  /// In es, this message translates to:
  /// **'Déjala vacía para conservar la guardada.'**
  String get passwordKeepHint;

  /// No description provided for @fieldRequired.
  ///
  /// In es, this message translates to:
  /// **'Este campo es obligatorio.'**
  String get fieldRequired;

  /// No description provided for @invalidHost.
  ///
  /// In es, this message translates to:
  /// **'Escribe un host o una dirección IP, sin esquema ni barras.'**
  String get invalidHost;

  /// No description provided for @invalidPort.
  ///
  /// In es, this message translates to:
  /// **'El puerto debe estar entre 1 y 65535.'**
  String get invalidPort;

  /// No description provided for @credentialRequired.
  ///
  /// In es, this message translates to:
  /// **'Introduce una contraseña o importa una llave.'**
  String get credentialRequired;

  /// No description provided for @connectionSaved.
  ///
  /// In es, this message translates to:
  /// **'Conexión guardada.'**
  String get connectionSaved;

  /// No description provided for @connectionDeleted.
  ///
  /// In es, this message translates to:
  /// **'Conexión eliminada.'**
  String get connectionDeleted;

  /// No description provided for @collectionNameLabel.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la colección'**
  String get collectionNameLabel;

  /// No description provided for @collectionFormNewTitle.
  ///
  /// In es, this message translates to:
  /// **'Nueva colección'**
  String get collectionFormNewTitle;

  /// No description provided for @collectionFormEditTitle.
  ///
  /// In es, this message translates to:
  /// **'Renombrar colección'**
  String get collectionFormEditTitle;

  /// No description provided for @collectionDeletedConnectionsKept.
  ///
  /// In es, this message translates to:
  /// **'Colección eliminada. Sus conexiones siguen disponibles sin colección.'**
  String get collectionDeletedConnectionsKept;

  /// No description provided for @confirmDeleteConnection.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar «{name}»? También se borrará su credencial guardada.'**
  String confirmDeleteConnection(String name);

  /// No description provided for @confirmDeleteCollection.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar «{name}»? Las conexiones no se borran.'**
  String confirmDeleteCollection(String name);

  /// No description provided for @hostKeyDialogTitle.
  ///
  /// In es, this message translates to:
  /// **'Huella del servidor'**
  String get hostKeyDialogTitle;

  /// No description provided for @hostKeyUnknownBody.
  ///
  /// In es, this message translates to:
  /// **'Es la primera conexión a {host}. Comprueba que la huella coincide con la del servidor antes de aceptar.'**
  String hostKeyUnknownBody(String host);

  /// No description provided for @hostKeyFingerprintLabel.
  ///
  /// In es, this message translates to:
  /// **'Huella SHA-256'**
  String get hostKeyFingerprintLabel;

  /// No description provided for @hostKeyKeyTypeLabel.
  ///
  /// In es, this message translates to:
  /// **'Tipo de clave'**
  String get hostKeyKeyTypeLabel;

  /// No description provided for @hostKeyAcceptAction.
  ///
  /// In es, this message translates to:
  /// **'Confiar y conectar'**
  String get hostKeyAcceptAction;

  /// No description provided for @hostKeyChangedTitle.
  ///
  /// In es, this message translates to:
  /// **'La huella del servidor ha cambiado'**
  String get hostKeyChangedTitle;

  /// No description provided for @hostKeyChangedBody.
  ///
  /// In es, this message translates to:
  /// **'La huella guardada para {host} no coincide con la que presenta ahora. Puede ser un ataque de intermediario, así que la conexión se ha bloqueado.'**
  String hostKeyChangedBody(String host);

  /// No description provided for @hostKeyForgetAction.
  ///
  /// In es, this message translates to:
  /// **'Borrar huella guardada'**
  String get hostKeyForgetAction;

  /// No description provided for @hostKeyForgotten.
  ///
  /// In es, this message translates to:
  /// **'Huella borrada. Vuelve a conectar para confirmar la nueva.'**
  String get hostKeyForgotten;

  /// No description provided for @workspaceEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Sin sesión'**
  String get workspaceEmptyTitle;

  /// No description provided for @workspaceEmptyBody.
  ///
  /// In es, this message translates to:
  /// **'Elige un servidor en la barra lateral para abrir una terminal.'**
  String get workspaceEmptyBody;

  /// No description provided for @terminalTab.
  ///
  /// In es, this message translates to:
  /// **'Terminal'**
  String get terminalTab;

  /// No description provided for @filesTab.
  ///
  /// In es, this message translates to:
  /// **'Archivos'**
  String get filesTab;

  /// No description provided for @disconnectAction.
  ///
  /// In es, this message translates to:
  /// **'Desconectar'**
  String get disconnectAction;

  /// No description provided for @reconnectAction.
  ///
  /// In es, this message translates to:
  /// **'Reconectar'**
  String get reconnectAction;

  /// No description provided for @maximizePanelAction.
  ///
  /// In es, this message translates to:
  /// **'Maximizar panel'**
  String get maximizePanelAction;

  /// No description provided for @restoreSplitAction.
  ///
  /// In es, this message translates to:
  /// **'Restaurar división'**
  String get restoreSplitAction;

  /// No description provided for @settingsTitle.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get settingsTitle;

  /// No description provided for @securitySection.
  ///
  /// In es, this message translates to:
  /// **'Seguridad'**
  String get securitySection;

  /// No description provided for @knownHostsTitle.
  ///
  /// In es, this message translates to:
  /// **'Huellas conocidas'**
  String get knownHostsTitle;

  /// No description provided for @knownHostsEmpty.
  ///
  /// In es, this message translates to:
  /// **'No hay huellas guardadas en este perfil.'**
  String get knownHostsEmpty;

  /// No description provided for @knownHostsEntry.
  ///
  /// In es, this message translates to:
  /// **'{host}:{port} · {type}'**
  String knownHostsEntry(String host, int port, String type);

  /// No description provided for @profileSection.
  ///
  /// In es, this message translates to:
  /// **'Perfil'**
  String get profileSection;

  /// No description provided for @appearanceSection.
  ///
  /// In es, this message translates to:
  /// **'Apariencia'**
  String get appearanceSection;

  /// No description provided for @themeLabel.
  ///
  /// In es, this message translates to:
  /// **'Tema'**
  String get themeLabel;

  /// No description provided for @themeSystem.
  ///
  /// In es, this message translates to:
  /// **'Sistema'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In es, this message translates to:
  /// **'Claro'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In es, this message translates to:
  /// **'Oscuro'**
  String get themeDark;

  /// No description provided for @terminalAlwaysDark.
  ///
  /// In es, this message translates to:
  /// **'Terminal siempre oscura'**
  String get terminalAlwaysDark;

  /// No description provided for @terminalAlwaysDarkHelp.
  ///
  /// In es, this message translates to:
  /// **'Usa la paleta oscura del terminal aunque la interfaz esté en claro.'**
  String get terminalAlwaysDarkHelp;

  /// No description provided for @manageProfilesAction.
  ///
  /// In es, this message translates to:
  /// **'Gestionar perfiles'**
  String get manageProfilesAction;

  /// No description provided for @profilesTitle.
  ///
  /// In es, this message translates to:
  /// **'Perfiles'**
  String get profilesTitle;

  /// No description provided for @currentProfileLabel.
  ///
  /// In es, this message translates to:
  /// **'Perfil activo'**
  String get currentProfileLabel;

  /// No description provided for @deleteProfileAction.
  ///
  /// In es, this message translates to:
  /// **'Eliminar perfil'**
  String get deleteProfileAction;

  /// No description provided for @confirmDeleteProfile.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar el perfil «{name}»? Se borrarán sus conexiones, huellas y credenciales, y no se puede deshacer.'**
  String confirmDeleteProfile(String name);

  /// No description provided for @profilePasswordPrompt.
  ///
  /// In es, this message translates to:
  /// **'Contraseña del perfil «{name}»'**
  String profilePasswordPrompt(String name);

  /// No description provided for @profileCreated.
  ///
  /// In es, this message translates to:
  /// **'Perfil creado.'**
  String get profileCreated;

  /// No description provided for @profileDeleted.
  ///
  /// In es, this message translates to:
  /// **'Perfil eliminado.'**
  String get profileDeleted;

  /// No description provided for @requireReauthLabel.
  ///
  /// In es, this message translates to:
  /// **'Requerir contraseña al editar'**
  String get requireReauthLabel;

  /// No description provided for @requireReauthHelp.
  ///
  /// In es, this message translates to:
  /// **'Pide la contraseña del perfil al guardar conexiones o credenciales.'**
  String get requireReauthHelp;

  /// No description provided for @reauthPromptTitle.
  ///
  /// In es, this message translates to:
  /// **'Confirma tu contraseña'**
  String get reauthPromptTitle;

  /// No description provided for @reauthPromptBody.
  ///
  /// In es, this message translates to:
  /// **'Este perfil pide la contraseña antes de guardar cambios en conexiones o credenciales.'**
  String get reauthPromptBody;

  /// No description provided for @errorUnknown.
  ///
  /// In es, this message translates to:
  /// **'Ha ocurrido un error inesperado.'**
  String get errorUnknown;

  /// No description provided for @navConnections.
  ///
  /// In es, this message translates to:
  /// **'Conexiones'**
  String get navConnections;

  /// No description provided for @navFingerprints.
  ///
  /// In es, this message translates to:
  /// **'Huellas'**
  String get navFingerprints;

  /// No description provided for @navSettings.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get navSettings;

  /// No description provided for @collapseSidebar.
  ///
  /// In es, this message translates to:
  /// **'Contraer barra lateral'**
  String get collapseSidebar;

  /// No description provided for @expandSidebar.
  ///
  /// In es, this message translates to:
  /// **'Expandir barra lateral'**
  String get expandSidebar;

  /// No description provided for @tabConnections.
  ///
  /// In es, this message translates to:
  /// **'Conexiones'**
  String get tabConnections;

  /// No description provided for @tabCloseSession.
  ///
  /// In es, this message translates to:
  /// **'Cerrar pestaña'**
  String get tabCloseSession;

  /// No description provided for @dashboardSearchHint.
  ///
  /// In es, this message translates to:
  /// **'Buscar por nombre, host, usuario o etiqueta'**
  String get dashboardSearchHint;

  /// No description provided for @dashboardGridView.
  ///
  /// In es, this message translates to:
  /// **'Cuadrícula'**
  String get dashboardGridView;

  /// No description provided for @dashboardListView.
  ///
  /// In es, this message translates to:
  /// **'Lista'**
  String get dashboardListView;

  /// No description provided for @dashboardSortLabel.
  ///
  /// In es, this message translates to:
  /// **'Ordenar'**
  String get dashboardSortLabel;

  /// No description provided for @dashboardSortByName.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get dashboardSortByName;

  /// No description provided for @dashboardSortByHost.
  ///
  /// In es, this message translates to:
  /// **'Host'**
  String get dashboardSortByHost;

  /// No description provided for @dashboardSortByRecent.
  ///
  /// In es, this message translates to:
  /// **'Más recientes'**
  String get dashboardSortByRecent;

  /// No description provided for @dashboardEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay conexiones'**
  String get dashboardEmptyTitle;

  /// No description provided for @dashboardEmptyBody.
  ///
  /// In es, this message translates to:
  /// **'Crea tu primera conexión o una colección para organizar tus servidores.'**
  String get dashboardEmptyBody;

  /// No description provided for @dashboardNoResults.
  ///
  /// In es, this message translates to:
  /// **'Ningún servidor coincide con la búsqueda.'**
  String get dashboardNoResults;

  /// No description provided for @dashboardClearFilters.
  ///
  /// In es, this message translates to:
  /// **'Limpiar filtros'**
  String get dashboardClearFilters;

  /// No description provided for @ungroupedSection.
  ///
  /// In es, this message translates to:
  /// **'Sin colección'**
  String get ungroupedSection;

  /// No description provided for @connectionOpenAction.
  ///
  /// In es, this message translates to:
  /// **'Abrir'**
  String get connectionOpenAction;

  /// No description provided for @typeSsh.
  ///
  /// In es, this message translates to:
  /// **'SSH'**
  String get typeSsh;

  /// No description provided for @typeSftp.
  ///
  /// In es, this message translates to:
  /// **'SFTP'**
  String get typeSftp;

  /// No description provided for @sftpInvalidName.
  ///
  /// In es, this message translates to:
  /// **'El nombre no puede contener «/».'**
  String get sftpInvalidName;

  /// No description provided for @serversCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Ningún servidor} =1{1 servidor} other{{count} servidores}}'**
  String serversCount(int count);

  /// No description provided for @terminalCopied.
  ///
  /// In es, this message translates to:
  /// **'Texto copiado'**
  String get terminalCopied;

  /// No description provided for @terminalCopyAction.
  ///
  /// In es, this message translates to:
  /// **'Copiar'**
  String get terminalCopyAction;

  /// No description provided for @terminalPasteAction.
  ///
  /// In es, this message translates to:
  /// **'Pegar'**
  String get terminalPasteAction;

  /// No description provided for @terminalSelectAllAction.
  ///
  /// In es, this message translates to:
  /// **'Seleccionar todo'**
  String get terminalSelectAllAction;

  /// No description provided for @terminalClearAction.
  ///
  /// In es, this message translates to:
  /// **'Limpiar pantalla'**
  String get terminalClearAction;

  /// No description provided for @terminalSearchHint.
  ///
  /// In es, this message translates to:
  /// **'Buscar en el historial'**
  String get terminalSearchHint;

  /// No description provided for @terminalSearchNoResults.
  ///
  /// In es, this message translates to:
  /// **'Sin coincidencias'**
  String get terminalSearchNoResults;

  /// No description provided for @terminalSearchMatches.
  ///
  /// In es, this message translates to:
  /// **'{current} de {total}'**
  String terminalSearchMatches(int current, int total);

  /// No description provided for @terminalSearchPrevious.
  ///
  /// In es, this message translates to:
  /// **'Coincidencia anterior'**
  String get terminalSearchPrevious;

  /// No description provided for @terminalSearchNext.
  ///
  /// In es, this message translates to:
  /// **'Coincidencia siguiente'**
  String get terminalSearchNext;

  /// No description provided for @terminalSearchClose.
  ///
  /// In es, this message translates to:
  /// **'Cerrar búsqueda'**
  String get terminalSearchClose;

  /// No description provided for @terminalZoomIn.
  ///
  /// In es, this message translates to:
  /// **'Aumentar tamaño de letra'**
  String get terminalZoomIn;

  /// No description provided for @terminalZoomOut.
  ///
  /// In es, this message translates to:
  /// **'Reducir tamaño de letra'**
  String get terminalZoomOut;

  /// No description provided for @terminalZoomReset.
  ///
  /// In es, this message translates to:
  /// **'Restablecer tamaño'**
  String get terminalZoomReset;

  /// No description provided for @terminalReadOnlyOn.
  ///
  /// In es, this message translates to:
  /// **'Modo solo lectura activado'**
  String get terminalReadOnlyOn;

  /// No description provided for @terminalReadOnlyOff.
  ///
  /// In es, this message translates to:
  /// **'Modo solo lectura desactivado'**
  String get terminalReadOnlyOff;

  /// No description provided for @terminalReadOnlyAction.
  ///
  /// In es, this message translates to:
  /// **'Modo solo lectura'**
  String get terminalReadOnlyAction;

  /// No description provided for @terminalKeyboardAction.
  ///
  /// In es, this message translates to:
  /// **'Mostrar teclado'**
  String get terminalKeyboardAction;

  /// No description provided for @terminalReadOnlyHint.
  ///
  /// In es, this message translates to:
  /// **'Bloquea el teclado para solo monitorear la salida.'**
  String get terminalReadOnlyHint;

  /// No description provided for @terminalReconnectAction.
  ///
  /// In es, this message translates to:
  /// **'Reconectar'**
  String get terminalReconnectAction;

  /// No description provided for @terminalCopyOnSelectLabel.
  ///
  /// In es, this message translates to:
  /// **'Copiar al seleccionar'**
  String get terminalCopyOnSelectLabel;

  /// No description provided for @terminalCopyOnSelectHelp.
  ///
  /// In es, this message translates to:
  /// **'Copia el texto al portapapeles apenas lo seleccionas.'**
  String get terminalCopyOnSelectHelp;

  /// No description provided for @connectionFailoverSection.
  ///
  /// In es, this message translates to:
  /// **'Red y encendido'**
  String get connectionFailoverSection;

  /// No description provided for @connectionLocalHostLabel.
  ///
  /// In es, this message translates to:
  /// **'IP local (LAN)'**
  String get connectionLocalHostLabel;

  /// No description provided for @connectionRemoteHostLabel.
  ///
  /// In es, this message translates to:
  /// **'IP remota / VPN / DDNS'**
  String get connectionRemoteHostLabel;

  /// No description provided for @connectionFailoverSwitch.
  ///
  /// In es, this message translates to:
  /// **'Failover automático de red'**
  String get connectionFailoverSwitch;

  /// No description provided for @connectionFailoverHelp.
  ///
  /// In es, this message translates to:
  /// **'Intenta la IP local durante 1,2 s y cambia a la remota si no responde.'**
  String get connectionFailoverHelp;

  /// No description provided for @connectionMacLabel.
  ///
  /// In es, this message translates to:
  /// **'Dirección MAC (Wake-on-LAN)'**
  String get connectionMacLabel;

  /// No description provided for @connectionWakeOnLanSwitch.
  ///
  /// In es, this message translates to:
  /// **'Mostrar botón Wake-on-LAN'**
  String get connectionWakeOnLanSwitch;

  /// No description provided for @connectionWakeOnLanHelp.
  ///
  /// In es, this message translates to:
  /// **'Envía un Magic Packet para encender el equipo físico antes de conectar.'**
  String get connectionWakeOnLanHelp;

  /// No description provided for @connectionEnvironmentLabel.
  ///
  /// In es, this message translates to:
  /// **'Etiqueta de entorno'**
  String get connectionEnvironmentLabel;

  /// No description provided for @connectionEnvironmentHomelab.
  ///
  /// In es, this message translates to:
  /// **'Homelab'**
  String get connectionEnvironmentHomelab;

  /// No description provided for @connectionEnvironmentProduction.
  ///
  /// In es, this message translates to:
  /// **'Producción'**
  String get connectionEnvironmentProduction;

  /// No description provided for @connectionEnvironmentStaging.
  ///
  /// In es, this message translates to:
  /// **'Pruebas'**
  String get connectionEnvironmentStaging;

  /// No description provided for @connectionEnvironmentNone.
  ///
  /// In es, this message translates to:
  /// **'Sin etiqueta'**
  String get connectionEnvironmentNone;

  /// No description provided for @wakeOnLanAction.
  ///
  /// In es, this message translates to:
  /// **'Encender (WoL)'**
  String get wakeOnLanAction;

  /// No description provided for @wakeOnLanSent.
  ///
  /// In es, this message translates to:
  /// **'Magic Packet enviado a {mac}.'**
  String wakeOnLanSent(String mac);

  /// No description provided for @wakeOnLanFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo enviar el Magic Packet.'**
  String get wakeOnLanFailed;

  /// No description provided for @failoverConnectedLan.
  ///
  /// In es, this message translates to:
  /// **'LAN'**
  String get failoverConnectedLan;

  /// No description provided for @failoverConnectedRemote.
  ///
  /// In es, this message translates to:
  /// **'Remoto'**
  String get failoverConnectedRemote;

  /// No description provided for @criticalCommandTitle.
  ///
  /// In es, this message translates to:
  /// **'Comando potencialmente destructivo'**
  String get criticalCommandTitle;

  /// No description provided for @criticalCommandBody.
  ///
  /// In es, this message translates to:
  /// **'Vas a ejecutar un comando que puede borrar datos o apagar el servidor. Revisa el texto antes de continuar.'**
  String get criticalCommandBody;

  /// No description provided for @criticalCommandSend.
  ///
  /// In es, this message translates to:
  /// **'Enviar de todas formas'**
  String get criticalCommandSend;

  /// No description provided for @criticalCommandBlocked.
  ///
  /// In es, this message translates to:
  /// **'Comando bloqueado por seguridad del entorno.'**
  String get criticalCommandBlocked;

  /// No description provided for @snippetsTitle.
  ///
  /// In es, this message translates to:
  /// **'Comandos rápidos'**
  String get snippetsTitle;

  /// No description provided for @snippetsEmpty.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay comandos guardados.'**
  String get snippetsEmpty;

  /// No description provided for @snippetsAddAction.
  ///
  /// In es, this message translates to:
  /// **'Añadir comando'**
  String get snippetsAddAction;

  /// No description provided for @snippetsEditAction.
  ///
  /// In es, this message translates to:
  /// **'Editar comando'**
  String get snippetsEditAction;

  /// No description provided for @snippetsNameLabel.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get snippetsNameLabel;

  /// No description provided for @snippetsCommandLabel.
  ///
  /// In es, this message translates to:
  /// **'Comando'**
  String get snippetsCommandLabel;

  /// No description provided for @snippetsRunAction.
  ///
  /// In es, this message translates to:
  /// **'Ejecutar'**
  String get snippetsRunAction;

  /// No description provided for @snippetsInsertAction.
  ///
  /// In es, this message translates to:
  /// **'Insertar'**
  String get snippetsInsertAction;

  /// No description provided for @snippetsDeleteAction.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get snippetsDeleteAction;

  /// No description provided for @snippetsVariableHint.
  ///
  /// In es, this message translates to:
  /// **'Usa variables entre doble llave para rellenarlas al ejecutar.'**
  String get snippetsVariableHint;

  /// No description provided for @snippetsMissingVariable.
  ///
  /// In es, this message translates to:
  /// **'Completa la variable «{name}».'**
  String snippetsMissingVariable(String name);

  /// No description provided for @serverAppsTab.
  ///
  /// In es, this message translates to:
  /// **'Servidor / Apps'**
  String get serverAppsTab;

  /// No description provided for @serverAppsNoDocker.
  ///
  /// In es, this message translates to:
  /// **'Este servidor no tiene Docker instalado.'**
  String get serverAppsNoDocker;

  /// No description provided for @serverAppsDetecting.
  ///
  /// In es, this message translates to:
  /// **'Detectando Docker…'**
  String get serverAppsDetecting;

  /// No description provided for @serverAppsMetricsUnavailable.
  ///
  /// In es, this message translates to:
  /// **'El servidor no expone métricas de hardware.'**
  String get serverAppsMetricsUnavailable;

  /// No description provided for @serverAppsRefresh.
  ///
  /// In es, this message translates to:
  /// **'Actualizar'**
  String get serverAppsRefresh;

  /// No description provided for @serverAppsPollingPaused.
  ///
  /// In es, this message translates to:
  /// **'Métricas en pausa'**
  String get serverAppsPollingPaused;

  /// No description provided for @serverAppsLastUpdate.
  ///
  /// In es, this message translates to:
  /// **'Actualizado {time}'**
  String serverAppsLastUpdate(String time);

  /// No description provided for @serverAppsCpuLabel.
  ///
  /// In es, this message translates to:
  /// **'CPU'**
  String get serverAppsCpuLabel;

  /// No description provided for @serverAppsMemoryLabel.
  ///
  /// In es, this message translates to:
  /// **'RAM'**
  String get serverAppsMemoryLabel;

  /// No description provided for @serverAppsTempLabel.
  ///
  /// In es, this message translates to:
  /// **'Temp'**
  String get serverAppsTempLabel;

  /// No description provided for @serverAppsDiskLabel.
  ///
  /// In es, this message translates to:
  /// **'Disco'**
  String get serverAppsDiskLabel;

  /// No description provided for @serverAppsUnavailable.
  ///
  /// In es, this message translates to:
  /// **'No disponible'**
  String get serverAppsUnavailable;

  /// No description provided for @serverAppsOtherContainers.
  ///
  /// In es, this message translates to:
  /// **'Sin proyecto'**
  String get serverAppsOtherContainers;

  /// No description provided for @serverAppsNoContainers.
  ///
  /// In es, this message translates to:
  /// **'No hay contenedores.'**
  String get serverAppsNoContainers;

  /// No description provided for @serverAppsEmptyFiltered.
  ///
  /// In es, this message translates to:
  /// **'Ningún contenedor coincide con la búsqueda.'**
  String get serverAppsEmptyFiltered;

  /// No description provided for @serverAppsSearchHint.
  ///
  /// In es, this message translates to:
  /// **'Buscar por nombre o imagen'**
  String get serverAppsSearchHint;

  /// No description provided for @serverAppsClearSearch.
  ///
  /// In es, this message translates to:
  /// **'Limpiar búsqueda'**
  String get serverAppsClearSearch;

  /// No description provided for @serverAppsFilterAll.
  ///
  /// In es, this message translates to:
  /// **'Todos'**
  String get serverAppsFilterAll;

  /// No description provided for @serverAppsFilterRunning.
  ///
  /// In es, this message translates to:
  /// **'Activos'**
  String get serverAppsFilterRunning;

  /// No description provided for @serverAppsFilterStopped.
  ///
  /// In es, this message translates to:
  /// **'Detenidos'**
  String get serverAppsFilterStopped;

  /// No description provided for @serverAppsContainerCount.
  ///
  /// In es, this message translates to:
  /// **'{count} contenedores'**
  String serverAppsContainerCount(int count);

  /// No description provided for @serverAppsPruneImagesAction.
  ///
  /// In es, this message translates to:
  /// **'Liberar imágenes'**
  String get serverAppsPruneImagesAction;

  /// No description provided for @serverAppsPruneImagesConfirm.
  ///
  /// In es, this message translates to:
  /// **'Se eliminarán las imágenes sin usar. ¿Continuar?'**
  String get serverAppsPruneImagesConfirm;

  /// No description provided for @serverAppsPruneSystemAction.
  ///
  /// In es, this message translates to:
  /// **'Limpieza del sistema'**
  String get serverAppsPruneSystemAction;

  /// No description provided for @serverAppsPruneSystemConfirm.
  ///
  /// In es, this message translates to:
  /// **'Se eliminarán contenedores detenidos, redes sin usar, imágenes colgantes y caché de compilación. Los volúmenes no se tocan. ¿Continuar?'**
  String get serverAppsPruneSystemConfirm;

  /// No description provided for @serverAppsPruneDone.
  ///
  /// In es, this message translates to:
  /// **'Espacio liberado.'**
  String get serverAppsPruneDone;

  /// No description provided for @serverAppsPruneReclaimable.
  ///
  /// In es, this message translates to:
  /// **'Recuperable: {size}'**
  String serverAppsPruneReclaimable(String size);

  /// No description provided for @serverAppsTunnelsAction.
  ///
  /// In es, this message translates to:
  /// **'Túneles locales'**
  String get serverAppsTunnelsAction;

  /// No description provided for @serverAppsTunnelsTitle.
  ///
  /// In es, this message translates to:
  /// **'Túneles de {name}'**
  String serverAppsTunnelsTitle(String name);

  /// No description provided for @serverAppsTunnelOpen.
  ///
  /// In es, this message translates to:
  /// **'Abrir túnel'**
  String get serverAppsTunnelOpen;

  /// No description provided for @serverAppsTunnelClose.
  ///
  /// In es, this message translates to:
  /// **'Cerrar túnel'**
  String get serverAppsTunnelClose;

  /// No description provided for @serverAppsTunnelOrigin.
  ///
  /// In es, this message translates to:
  /// **'Origen'**
  String get serverAppsTunnelOrigin;

  /// No description provided for @serverAppsTunnelDestination.
  ///
  /// In es, this message translates to:
  /// **'Destino'**
  String get serverAppsTunnelDestination;

  /// No description provided for @serverAppsTunnelCopy.
  ///
  /// In es, this message translates to:
  /// **'Copiar URL'**
  String get serverAppsTunnelCopy;

  /// No description provided for @serverAppsTunnelCopied.
  ///
  /// In es, this message translates to:
  /// **'URL copiada.'**
  String get serverAppsTunnelCopied;

  /// No description provided for @serverAppsTunnelFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir el túnel.'**
  String get serverAppsTunnelFailed;

  /// No description provided for @serverAppsTunnelNoPorts.
  ///
  /// In es, this message translates to:
  /// **'Este contenedor no publica puertos.'**
  String get serverAppsTunnelNoPorts;

  /// No description provided for @serverAppsDetailsAction.
  ///
  /// In es, this message translates to:
  /// **'Detalles'**
  String get serverAppsDetailsAction;

  /// No description provided for @serverAppsStatsAction.
  ///
  /// In es, this message translates to:
  /// **'Métricas'**
  String get serverAppsStatsAction;

  /// No description provided for @serverAppsStatsLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando métricas…'**
  String get serverAppsStatsLoading;

  /// No description provided for @serverAppsInspectTitle.
  ///
  /// In es, this message translates to:
  /// **'Detalles de {name}'**
  String serverAppsInspectTitle(String name);

  /// No description provided for @serverAppsInspectImage.
  ///
  /// In es, this message translates to:
  /// **'Imagen'**
  String get serverAppsInspectImage;

  /// No description provided for @serverAppsInspectEnv.
  ///
  /// In es, this message translates to:
  /// **'Variables de entorno'**
  String get serverAppsInspectEnv;

  /// No description provided for @serverAppsInspectMounts.
  ///
  /// In es, this message translates to:
  /// **'Montajes'**
  String get serverAppsInspectMounts;

  /// No description provided for @serverAppsInspectNetworks.
  ///
  /// In es, this message translates to:
  /// **'Redes'**
  String get serverAppsInspectNetworks;

  /// No description provided for @serverAppsInspectPorts.
  ///
  /// In es, this message translates to:
  /// **'Puertos'**
  String get serverAppsInspectPorts;

  /// No description provided for @serverAppsInspectLabels.
  ///
  /// In es, this message translates to:
  /// **'Etiquetas'**
  String get serverAppsInspectLabels;

  /// No description provided for @serverAppsInspectCommand.
  ///
  /// In es, this message translates to:
  /// **'Comando'**
  String get serverAppsInspectCommand;

  /// No description provided for @serverAppsInspectHealth.
  ///
  /// In es, this message translates to:
  /// **'Salud'**
  String get serverAppsInspectHealth;

  /// No description provided for @serverAppsInspectEmpty.
  ///
  /// In es, this message translates to:
  /// **'No hay detalles disponibles.'**
  String get serverAppsInspectEmpty;

  /// No description provided for @serverAppsRevealSecrets.
  ///
  /// In es, this message translates to:
  /// **'Mostrar valores'**
  String get serverAppsRevealSecrets;

  /// No description provided for @serverAppsHideSecrets.
  ///
  /// In es, this message translates to:
  /// **'Ocultar valores'**
  String get serverAppsHideSecrets;

  /// No description provided for @serverAppsCopyAction.
  ///
  /// In es, this message translates to:
  /// **'Copiar'**
  String get serverAppsCopyAction;

  /// No description provided for @serverAppsCopied.
  ///
  /// In es, this message translates to:
  /// **'Copiado.'**
  String get serverAppsCopied;

  /// No description provided for @containerStatusRunning.
  ///
  /// In es, this message translates to:
  /// **'Activo'**
  String get containerStatusRunning;

  /// No description provided for @containerStatusExited.
  ///
  /// In es, this message translates to:
  /// **'Detenido'**
  String get containerStatusExited;

  /// No description provided for @containerStatusRestarting.
  ///
  /// In es, this message translates to:
  /// **'Reiniciando'**
  String get containerStatusRestarting;

  /// No description provided for @containerStatusPaused.
  ///
  /// In es, this message translates to:
  /// **'Pausado'**
  String get containerStatusPaused;

  /// No description provided for @containerStatusError.
  ///
  /// In es, this message translates to:
  /// **'Error'**
  String get containerStatusError;

  /// No description provided for @containerStatusUnknown.
  ///
  /// In es, this message translates to:
  /// **'Desconocido'**
  String get containerStatusUnknown;

  /// No description provided for @containerStartAction.
  ///
  /// In es, this message translates to:
  /// **'Iniciar'**
  String get containerStartAction;

  /// No description provided for @containerStopAction.
  ///
  /// In es, this message translates to:
  /// **'Detener'**
  String get containerStopAction;

  /// No description provided for @containerRestartAction.
  ///
  /// In es, this message translates to:
  /// **'Reiniciar'**
  String get containerRestartAction;

  /// No description provided for @containerShellAction.
  ///
  /// In es, this message translates to:
  /// **'Abrir shell'**
  String get containerShellAction;

  /// No description provided for @containerLogsAction.
  ///
  /// In es, this message translates to:
  /// **'Ver logs'**
  String get containerLogsAction;

  /// No description provided for @containerConfirmStop.
  ///
  /// In es, this message translates to:
  /// **'¿Detener «{name}»? Si es un servicio crítico, puede dejar de responder.'**
  String containerConfirmStop(String name);

  /// No description provided for @containerConfirmRestart.
  ///
  /// In es, this message translates to:
  /// **'¿Reiniciar «{name}»? Habrá unos segundos sin servicio.'**
  String containerConfirmRestart(String name);

  /// No description provided for @containerLogsTitle.
  ///
  /// In es, this message translates to:
  /// **'Logs de {name}'**
  String containerLogsTitle(String name);

  /// No description provided for @containerLogsFilterHint.
  ///
  /// In es, this message translates to:
  /// **'Filtrar (p. ej. error, warn)'**
  String get containerLogsFilterHint;

  /// No description provided for @containerLogsEmpty.
  ///
  /// In es, this message translates to:
  /// **'El contenedor no tiene logs recientes.'**
  String get containerLogsEmpty;

  /// No description provided for @containerLogsLive.
  ///
  /// In es, this message translates to:
  /// **'En directo'**
  String get containerLogsLive;

  /// No description provided for @containerLogsStopped.
  ///
  /// In es, this message translates to:
  /// **'Transmisión detenida'**
  String get containerLogsStopped;

  /// No description provided for @containerLogsWaiting.
  ///
  /// In es, this message translates to:
  /// **'Esperando salida…'**
  String get containerLogsWaiting;

  /// No description provided for @containerLogsCopyAction.
  ///
  /// In es, this message translates to:
  /// **'Copiar'**
  String get containerLogsCopyAction;

  /// No description provided for @containerLogsClearAction.
  ///
  /// In es, this message translates to:
  /// **'Limpiar'**
  String get containerLogsClearAction;

  /// No description provided for @containerLogsCopied.
  ///
  /// In es, this message translates to:
  /// **'Logs copiados.'**
  String get containerLogsCopied;

  /// No description provided for @serverAppsActionFailed.
  ///
  /// In es, this message translates to:
  /// **'La operación falló en el servidor.'**
  String get serverAppsActionFailed;

  /// No description provided for @serverAppsSudoRequired.
  ///
  /// In es, this message translates to:
  /// **'Este servidor necesita sudo para Docker. Se pedirá la contraseña al ejecutar acciones.'**
  String get serverAppsSudoRequired;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
