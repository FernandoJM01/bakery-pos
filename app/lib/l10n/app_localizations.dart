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
/// import 'l10n/app_localizations.dart';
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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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

  /// Nombre de la aplicación
  ///
  /// In es, this message translates to:
  /// **'Cowbread POS'**
  String get appTitle;

  /// No description provided for @commonConfirm.
  ///
  /// In es, this message translates to:
  /// **'Confirmar'**
  String get commonConfirm;

  /// No description provided for @commonCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get commonCancel;

  /// No description provided for @dateRangeQuick.
  ///
  /// In es, this message translates to:
  /// **'Rápido'**
  String get dateRangeQuick;

  /// No description provided for @dateRangeToday.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get dateRangeToday;

  /// No description provided for @dateRangeYesterday.
  ///
  /// In es, this message translates to:
  /// **'Ayer'**
  String get dateRangeYesterday;

  /// No description provided for @dateRangeLast7.
  ///
  /// In es, this message translates to:
  /// **'Últimos 7 días'**
  String get dateRangeLast7;

  /// No description provided for @dateRangeLast30.
  ///
  /// In es, this message translates to:
  /// **'Últimos 30 días'**
  String get dateRangeLast30;

  /// No description provided for @dateRangeThisMonth.
  ///
  /// In es, this message translates to:
  /// **'Este mes'**
  String get dateRangeThisMonth;

  /// No description provided for @dateRangeLastMonth.
  ///
  /// In es, this message translates to:
  /// **'Mes pasado'**
  String get dateRangeLastMonth;

  /// No description provided for @dateRangePick.
  ///
  /// In es, this message translates to:
  /// **'Elige el día de inicio y el de fin'**
  String get dateRangePick;

  /// No description provided for @dateRangeApply.
  ///
  /// In es, this message translates to:
  /// **'Aplicar'**
  String get dateRangeApply;

  /// No description provided for @dateRangeDays.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 día} other{{count} días}}'**
  String dateRangeDays(int count);

  /// No description provided for @commonAccept.
  ///
  /// In es, this message translates to:
  /// **'Aceptar'**
  String get commonAccept;

  /// No description provided for @commonSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get commonSave;

  /// No description provided for @commonClose.
  ///
  /// In es, this message translates to:
  /// **'Cerrar'**
  String get commonClose;

  /// No description provided for @commonLogout.
  ///
  /// In es, this message translates to:
  /// **'Cerrar sesión'**
  String get commonLogout;

  /// No description provided for @commonRetry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get commonRetry;

  /// No description provided for @commonBack.
  ///
  /// In es, this message translates to:
  /// **'Regresar'**
  String get commonBack;

  /// No description provided for @validationFailed.
  ///
  /// In es, this message translates to:
  /// **'Revisa los datos.'**
  String get validationFailed;

  /// No description provided for @statusOnline.
  ///
  /// In es, this message translates to:
  /// **'En línea'**
  String get statusOnline;

  /// No description provided for @statusOffline.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión'**
  String get statusOffline;

  /// No description provided for @navSales.
  ///
  /// In es, this message translates to:
  /// **'Ventas'**
  String get navSales;

  /// No description provided for @navCash.
  ///
  /// In es, this message translates to:
  /// **'Caja'**
  String get navCash;

  /// No description provided for @navProduction.
  ///
  /// In es, this message translates to:
  /// **'Producción'**
  String get navProduction;

  /// No description provided for @navOrders.
  ///
  /// In es, this message translates to:
  /// **'Pedidos'**
  String get navOrders;

  /// No description provided for @navOven.
  ///
  /// In es, this message translates to:
  /// **'Horno'**
  String get navOven;

  /// No description provided for @navCatalog.
  ///
  /// In es, this message translates to:
  /// **'Catálogo'**
  String get navCatalog;

  /// No description provided for @navStaff.
  ///
  /// In es, this message translates to:
  /// **'Personal'**
  String get navStaff;

  /// No description provided for @navDevices.
  ///
  /// In es, this message translates to:
  /// **'Dispositivos'**
  String get navDevices;

  /// No description provided for @navBranches.
  ///
  /// In es, this message translates to:
  /// **'Sucursales'**
  String get navBranches;

  /// No description provided for @navReports.
  ///
  /// In es, this message translates to:
  /// **'Reportes'**
  String get navReports;

  /// No description provided for @navAudit.
  ///
  /// In es, this message translates to:
  /// **'Auditoría'**
  String get navAudit;

  /// No description provided for @navSettings.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get navSettings;

  /// No description provided for @enrollmentTitle.
  ///
  /// In es, this message translates to:
  /// **'Inscripción de Dispositivo'**
  String get enrollmentTitle;

  /// No description provided for @enrollmentSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Ingresa el código generado en el portal de administración'**
  String get enrollmentSubtitle;

  /// No description provided for @enrollmentCodeLabel.
  ///
  /// In es, this message translates to:
  /// **'Código de inscripción'**
  String get enrollmentCodeLabel;

  /// No description provided for @enrollmentCodeHint.
  ///
  /// In es, this message translates to:
  /// **'Ej. 8 caracteres'**
  String get enrollmentCodeHint;

  /// No description provided for @enrollmentServerUrlLabel.
  ///
  /// In es, this message translates to:
  /// **'URL del servidor'**
  String get enrollmentServerUrlLabel;

  /// No description provided for @enrollmentServerUrlHint.
  ///
  /// In es, this message translates to:
  /// **'http://localhost:3000'**
  String get enrollmentServerUrlHint;

  /// No description provided for @enrollmentSubmitButton.
  ///
  /// In es, this message translates to:
  /// **'Inscribir dispositivo'**
  String get enrollmentSubmitButton;

  /// No description provided for @enrollmentSubmitting.
  ///
  /// In es, this message translates to:
  /// **'Inscribiendo...'**
  String get enrollmentSubmitting;

  /// No description provided for @enrollmentSuccess.
  ///
  /// In es, this message translates to:
  /// **'Dispositivo inscrito correctamente'**
  String get enrollmentSuccess;

  /// No description provided for @enrollmentCodeInvalid.
  ///
  /// In es, this message translates to:
  /// **'El código es inválido o ha expirado'**
  String get enrollmentCodeInvalid;

  /// No description provided for @enrollmentRateLimited.
  ///
  /// In es, this message translates to:
  /// **'Demasiados intentos. Espera unos minutos e intenta de nuevo.'**
  String get enrollmentRateLimited;

  /// No description provided for @enrollmentValidationFailed.
  ///
  /// In es, this message translates to:
  /// **'Revisa el código ingresado.'**
  String get enrollmentValidationFailed;

  /// No description provided for @enrollmentNetworkError.
  ///
  /// In es, this message translates to:
  /// **'Error de conexión con el servidor. Verifique la URL y la red.'**
  String get enrollmentNetworkError;

  /// No description provided for @enrollmentInvalidUrl.
  ///
  /// In es, this message translates to:
  /// **'Ingrese una URL válida (ej. http://192.168.1.100:3000)'**
  String get enrollmentInvalidUrl;

  /// No description provided for @enrollmentCodeRequired.
  ///
  /// In es, this message translates to:
  /// **'El código debe tener exactamente 8 caracteres'**
  String get enrollmentCodeRequired;

  /// No description provided for @loginSelectStaff.
  ///
  /// In es, this message translates to:
  /// **'Selecciona tu usuario'**
  String get loginSelectStaff;

  /// No description provided for @loginEnterPin.
  ///
  /// In es, this message translates to:
  /// **'Ingresa tu PIN'**
  String get loginEnterPin;

  /// No description provided for @loginPinHint.
  ///
  /// In es, this message translates to:
  /// **'PIN de 4 a 6 dígitos'**
  String get loginPinHint;

  /// No description provided for @loginButton.
  ///
  /// In es, this message translates to:
  /// **'Entrar'**
  String get loginButton;

  /// No description provided for @loginInvalidPin.
  ///
  /// In es, this message translates to:
  /// **'PIN incorrecto'**
  String get loginInvalidPin;

  /// No description provided for @loginLocked.
  ///
  /// In es, this message translates to:
  /// **'Demasiados intentos fallidos. Bloqueado temporalmente.'**
  String get loginLocked;

  /// Mensaje de bloqueo temporal con hora
  ///
  /// In es, this message translates to:
  /// **'Demasiados intentos. Bloqueado hasta las {time}.'**
  String loginLockedUntil(String time);

  /// No description provided for @loginStaffNotAllowed.
  ///
  /// In es, this message translates to:
  /// **'Usuario no autorizado en esta sucursal o inactivo'**
  String get loginStaffNotAllowed;

  /// No description provided for @loginOfflineSession.
  ///
  /// In es, this message translates to:
  /// **'Sesión sin conexión'**
  String get loginOfflineSession;

  /// No description provided for @loginNoStaff.
  ///
  /// In es, this message translates to:
  /// **'No hay personal disponible. Sincroniza el dispositivo.'**
  String get loginNoStaff;

  /// No description provided for @loginSyncSuccess.
  ///
  /// In es, this message translates to:
  /// **'Personal sincronizado correctamente'**
  String get loginSyncSuccess;

  /// No description provided for @loginSyncFailed.
  ///
  /// In es, this message translates to:
  /// **'Error al sincronizar personal con el servidor'**
  String get loginSyncFailed;

  /// No description provided for @backofficeLoginTitle.
  ///
  /// In es, this message translates to:
  /// **'Acceso a Administración'**
  String get backofficeLoginTitle;

  /// No description provided for @backofficeEmailLabel.
  ///
  /// In es, this message translates to:
  /// **'Correo electrónico'**
  String get backofficeEmailLabel;

  /// No description provided for @backofficePasswordLabel.
  ///
  /// In es, this message translates to:
  /// **'Contraseña'**
  String get backofficePasswordLabel;

  /// No description provided for @backofficeLoginButton.
  ///
  /// In es, this message translates to:
  /// **'Iniciar sesión'**
  String get backofficeLoginButton;

  /// No description provided for @backofficeInvalidCredentials.
  ///
  /// In es, this message translates to:
  /// **'Credenciales inválidas'**
  String get backofficeInvalidCredentials;

  /// Mensaje de bloqueo temporal en back office
  ///
  /// In es, this message translates to:
  /// **'Demasiados intentos. Bloqueado hasta las {time}.'**
  String backofficeLockedUntil(String time);

  /// No description provided for @backofficeTitle.
  ///
  /// In es, this message translates to:
  /// **'Panel de Administración'**
  String get backofficeTitle;

  /// No description provided for @backofficeNoPermissions.
  ///
  /// In es, this message translates to:
  /// **'No tiene permisos para acceder a ninguna sección'**
  String get backofficeNoPermissions;

  /// No description provided for @branchesTitle.
  ///
  /// In es, this message translates to:
  /// **'Sucursales'**
  String get branchesTitle;

  /// No description provided for @branchesNew.
  ///
  /// In es, this message translates to:
  /// **'Nueva sucursal'**
  String get branchesNew;

  /// No description provided for @branchesEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar sucursal'**
  String get branchesEdit;

  /// No description provided for @branchesCode.
  ///
  /// In es, this message translates to:
  /// **'Código'**
  String get branchesCode;

  /// No description provided for @branchesName.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get branchesName;

  /// No description provided for @branchesAddress.
  ///
  /// In es, this message translates to:
  /// **'Dirección'**
  String get branchesAddress;

  /// No description provided for @branchesTimezone.
  ///
  /// In es, this message translates to:
  /// **'Zona horaria'**
  String get branchesTimezone;

  /// No description provided for @branchesStatus.
  ///
  /// In es, this message translates to:
  /// **'Estado'**
  String get branchesStatus;

  /// No description provided for @branchesActive.
  ///
  /// In es, this message translates to:
  /// **'Activa'**
  String get branchesActive;

  /// No description provided for @branchesInactive.
  ///
  /// In es, this message translates to:
  /// **'Inactiva'**
  String get branchesInactive;

  /// No description provided for @branchesCodeImmutable.
  ///
  /// In es, this message translates to:
  /// **'El código no se puede modificar'**
  String get branchesCodeImmutable;

  /// No description provided for @branchesCodeInvalid.
  ///
  /// In es, this message translates to:
  /// **'El código debe tener entre 2 y 10 caracteres alfanuméricos en mayúsculas'**
  String get branchesCodeInvalid;

  /// No description provided for @branchesNameRequired.
  ///
  /// In es, this message translates to:
  /// **'El nombre es obligatorio'**
  String get branchesNameRequired;

  /// No description provided for @branchesNameInvalid.
  ///
  /// In es, this message translates to:
  /// **'El nombre debe tener entre 1 y 120 caracteres'**
  String get branchesNameInvalid;

  /// No description provided for @branchesTimezoneRequired.
  ///
  /// In es, this message translates to:
  /// **'La zona horaria es obligatoria'**
  String get branchesTimezoneRequired;

  /// No description provided for @branchesEmpty.
  ///
  /// In es, this message translates to:
  /// **'No hay sucursales registradas'**
  String get branchesEmpty;

  /// No description provided for @branchesCreateSuccess.
  ///
  /// In es, this message translates to:
  /// **'Sucursal creada exitosamente'**
  String get branchesCreateSuccess;

  /// No description provided for @branchesUpdateSuccess.
  ///
  /// In es, this message translates to:
  /// **'Sucursal actualizada exitosamente'**
  String get branchesUpdateSuccess;

  /// No description provided for @branchesCodeConflict.
  ///
  /// In es, this message translates to:
  /// **'Ya existe una sucursal con ese código'**
  String get branchesCodeConflict;

  /// No description provided for @branchesErrorLoading.
  ///
  /// In es, this message translates to:
  /// **'Error al cargar las sucursales'**
  String get branchesErrorLoading;

  /// No description provided for @branchesSaving.
  ///
  /// In es, this message translates to:
  /// **'Guardando...'**
  String get branchesSaving;

  /// No description provided for @timezoneMexicoCity.
  ///
  /// In es, this message translates to:
  /// **'Centro (Ciudad de México)'**
  String get timezoneMexicoCity;

  /// No description provided for @timezoneCancun.
  ///
  /// In es, this message translates to:
  /// **'Sureste (Cancún)'**
  String get timezoneCancun;

  /// No description provided for @timezoneMerida.
  ///
  /// In es, this message translates to:
  /// **'Centro (Mérida)'**
  String get timezoneMerida;

  /// No description provided for @timezoneMonterrey.
  ///
  /// In es, this message translates to:
  /// **'Centro (Monterrey)'**
  String get timezoneMonterrey;

  /// No description provided for @timezoneMatamoros.
  ///
  /// In es, this message translates to:
  /// **'Frontera Norte (Matamoros)'**
  String get timezoneMatamoros;

  /// No description provided for @timezoneChihuahua.
  ///
  /// In es, this message translates to:
  /// **'Montaña (Chihuahua)'**
  String get timezoneChihuahua;

  /// No description provided for @timezoneCiudadJuarez.
  ///
  /// In es, this message translates to:
  /// **'Frontera Norte (Ciudad Juárez)'**
  String get timezoneCiudadJuarez;

  /// No description provided for @timezoneOjinaga.
  ///
  /// In es, this message translates to:
  /// **'Frontera Norte (Ojinaga)'**
  String get timezoneOjinaga;

  /// No description provided for @timezoneMazatlan.
  ///
  /// In es, this message translates to:
  /// **'Pacífico (Mazatlán)'**
  String get timezoneMazatlan;

  /// No description provided for @timezoneBahiaBanderas.
  ///
  /// In es, this message translates to:
  /// **'Centro (Bahía de Banderas)'**
  String get timezoneBahiaBanderas;

  /// No description provided for @timezoneHermosillo.
  ///
  /// In es, this message translates to:
  /// **'Pacífico (Hermosillo)'**
  String get timezoneHermosillo;

  /// No description provided for @timezoneTijuana.
  ///
  /// In es, this message translates to:
  /// **'Noroeste (Tijuana)'**
  String get timezoneTijuana;

  /// No description provided for @approvalTitle.
  ///
  /// In es, this message translates to:
  /// **'Aprobación de Gerente'**
  String get approvalTitle;

  /// No description provided for @approvalPinPrompt.
  ///
  /// In es, this message translates to:
  /// **'Ingrese PIN de gerente para aprobar esta acción'**
  String get approvalPinPrompt;

  /// No description provided for @approvalGranted.
  ///
  /// In es, this message translates to:
  /// **'Acción aprobada'**
  String get approvalGranted;

  /// No description provided for @approvalDenied.
  ///
  /// In es, this message translates to:
  /// **'Aprobación denegada'**
  String get approvalDenied;

  /// No description provided for @approvalSelectApprover.
  ///
  /// In es, this message translates to:
  /// **'Selecciona quién autoriza'**
  String get approvalSelectApprover;

  /// No description provided for @approvalNoApprovers.
  ///
  /// In es, this message translates to:
  /// **'No hay personal con permiso para autorizar esta acción'**
  String get approvalNoApprovers;

  /// No description provided for @approvalPermissionDenied.
  ///
  /// In es, this message translates to:
  /// **'El usuario no tiene permiso para autorizar esta acción'**
  String get approvalPermissionDenied;

  /// No description provided for @approvalInvalidPin.
  ///
  /// In es, this message translates to:
  /// **'PIN incorrecto'**
  String get approvalInvalidPin;

  /// No description provided for @approvalLocked.
  ///
  /// In es, this message translates to:
  /// **'Demasiados intentos. Bloqueado temporalmente.'**
  String get approvalLocked;

  /// No description provided for @debugOpenDrawerNoSale.
  ///
  /// In es, this message translates to:
  /// **'Abrir cajón sin venta (demo)'**
  String get debugOpenDrawerNoSale;

  /// No description provided for @deviceRevokedTitle.
  ///
  /// In es, this message translates to:
  /// **'Dispositivo revocado'**
  String get deviceRevokedTitle;

  /// No description provided for @deviceRevokedMessage.
  ///
  /// In es, this message translates to:
  /// **'Este dispositivo ha sido revocado. Los datos locales serán eliminados.'**
  String get deviceRevokedMessage;

  /// No description provided for @placeholderSectionTitle.
  ///
  /// In es, this message translates to:
  /// **'Sección en desarrollo'**
  String get placeholderSectionTitle;

  /// No description provided for @placeholderSectionMessage.
  ///
  /// In es, this message translates to:
  /// **'Esta funcionalidad estará disponible en un próximo hito.'**
  String get placeholderSectionMessage;

  /// No description provided for @commonRefresh.
  ///
  /// In es, this message translates to:
  /// **'Actualizar'**
  String get commonRefresh;

  /// No description provided for @adminConflict.
  ///
  /// In es, this message translates to:
  /// **'Ya existe un registro con esos datos.'**
  String get adminConflict;

  /// No description provided for @adminNotFound.
  ///
  /// In es, this message translates to:
  /// **'Ya no existe. Actualiza la lista.'**
  String get adminNotFound;

  /// No description provided for @adminPermissionDenied.
  ///
  /// In es, this message translates to:
  /// **'No tienes permiso para hacer esto.'**
  String get adminPermissionDenied;

  /// No description provided for @allBranches.
  ///
  /// In es, this message translates to:
  /// **'Todas las sucursales'**
  String get allBranches;

  /// No description provided for @allRoles.
  ///
  /// In es, this message translates to:
  /// **'Todos los puestos'**
  String get allRoles;

  /// No description provided for @roleOwner.
  ///
  /// In es, this message translates to:
  /// **'Dueño'**
  String get roleOwner;

  /// No description provided for @roleBranchManager.
  ///
  /// In es, this message translates to:
  /// **'Gerente de sucursal'**
  String get roleBranchManager;

  /// No description provided for @roleCashier.
  ///
  /// In es, this message translates to:
  /// **'Cajero'**
  String get roleCashier;

  /// No description provided for @roleBaker.
  ///
  /// In es, this message translates to:
  /// **'Panadero'**
  String get roleBaker;

  /// No description provided for @staffTitle.
  ///
  /// In es, this message translates to:
  /// **'Personal'**
  String get staffTitle;

  /// No description provided for @staffNew.
  ///
  /// In es, this message translates to:
  /// **'Nueva persona'**
  String get staffNew;

  /// No description provided for @staffEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar persona'**
  String get staffEdit;

  /// No description provided for @staffFullName.
  ///
  /// In es, this message translates to:
  /// **'Nombre completo'**
  String get staffFullName;

  /// No description provided for @staffFullNameInvalid.
  ///
  /// In es, this message translates to:
  /// **'Escribe el nombre completo (máximo 120 caracteres)'**
  String get staffFullNameInvalid;

  /// No description provided for @staffDisplayName.
  ///
  /// In es, this message translates to:
  /// **'Nombre en la caja'**
  String get staffDisplayName;

  /// No description provided for @staffDisplayNameHelp.
  ///
  /// In es, this message translates to:
  /// **'Así aparece en la pantalla de PIN'**
  String get staffDisplayNameHelp;

  /// No description provided for @staffDisplayNameInvalid.
  ///
  /// In es, this message translates to:
  /// **'Escribe un nombre corto (máximo 30 caracteres)'**
  String get staffDisplayNameInvalid;

  /// No description provided for @staffRole.
  ///
  /// In es, this message translates to:
  /// **'Puesto'**
  String get staffRole;

  /// No description provided for @staffBranch.
  ///
  /// In es, this message translates to:
  /// **'Sucursal'**
  String get staffBranch;

  /// No description provided for @staffBranches.
  ///
  /// In es, this message translates to:
  /// **'Sucursales'**
  String get staffBranches;

  /// No description provided for @staffBranchesRequired.
  ///
  /// In es, this message translates to:
  /// **'Elige al menos una sucursal'**
  String get staffBranchesRequired;

  /// No description provided for @staffEmail.
  ///
  /// In es, this message translates to:
  /// **'Correo'**
  String get staffEmail;

  /// No description provided for @staffEmailOptional.
  ///
  /// In es, this message translates to:
  /// **'Correo (opcional, para entrar a la administración)'**
  String get staffEmailOptional;

  /// No description provided for @staffEmailRequired.
  ///
  /// In es, this message translates to:
  /// **'El correo es obligatorio para entrar a la administración'**
  String get staffEmailRequired;

  /// No description provided for @staffEmailInvalid.
  ///
  /// In es, this message translates to:
  /// **'Escribe un correo válido'**
  String get staffEmailInvalid;

  /// No description provided for @staffPassword.
  ///
  /// In es, this message translates to:
  /// **'Contraseña'**
  String get staffPassword;

  /// No description provided for @staffNewPasswordOptional.
  ///
  /// In es, this message translates to:
  /// **'Nueva contraseña (déjala vacía para no cambiarla)'**
  String get staffNewPasswordOptional;

  /// No description provided for @staffPasswordHelp.
  ///
  /// In es, this message translates to:
  /// **'Mínimo 10 caracteres. Cambiarla cierra sus sesiones abiertas.'**
  String get staffPasswordHelp;

  /// No description provided for @staffPasswordRequired.
  ///
  /// In es, this message translates to:
  /// **'El dueño necesita contraseña'**
  String get staffPasswordRequired;

  /// No description provided for @staffPasswordTooShort.
  ///
  /// In es, this message translates to:
  /// **'La contraseña debe tener al menos 10 caracteres'**
  String get staffPasswordTooShort;

  /// No description provided for @staffPin.
  ///
  /// In es, this message translates to:
  /// **'PIN (4 a 6 dígitos)'**
  String get staffPin;

  /// No description provided for @staffPinConfirm.
  ///
  /// In es, this message translates to:
  /// **'Repite el PIN'**
  String get staffPinConfirm;

  /// No description provided for @staffPinInvalid.
  ///
  /// In es, this message translates to:
  /// **'El PIN debe tener de 4 a 6 dígitos'**
  String get staffPinInvalid;

  /// No description provided for @staffPinMismatch.
  ///
  /// In es, this message translates to:
  /// **'Los PIN no coinciden'**
  String get staffPinMismatch;

  /// No description provided for @staffShowInactive.
  ///
  /// In es, this message translates to:
  /// **'Mostrar dados de baja'**
  String get staffShowInactive;

  /// No description provided for @staffActive.
  ///
  /// In es, this message translates to:
  /// **'Activo'**
  String get staffActive;

  /// No description provided for @staffInactive.
  ///
  /// In es, this message translates to:
  /// **'Dado de baja'**
  String get staffInactive;

  /// No description provided for @staffLocked.
  ///
  /// In es, this message translates to:
  /// **'Bloqueado'**
  String get staffLocked;

  /// No description provided for @staffEmpty.
  ///
  /// In es, this message translates to:
  /// **'No hay personal con estos filtros'**
  String get staffEmpty;

  /// No description provided for @staffErrorLoading.
  ///
  /// In es, this message translates to:
  /// **'Error al cargar el personal'**
  String get staffErrorLoading;

  /// No description provided for @staffCreated.
  ///
  /// In es, this message translates to:
  /// **'Persona agregada'**
  String get staffCreated;

  /// No description provided for @staffUpdated.
  ///
  /// In es, this message translates to:
  /// **'Cambios guardados'**
  String get staffUpdated;

  /// No description provided for @staffResetPin.
  ///
  /// In es, this message translates to:
  /// **'Cambiar PIN'**
  String get staffResetPin;

  /// No description provided for @staffResetPinMessage.
  ///
  /// In es, this message translates to:
  /// **'El nuevo PIN funciona de inmediato. Se desbloquea la cuenta y se cierran sus sesiones abiertas.'**
  String get staffResetPinMessage;

  /// No description provided for @staffPinChanged.
  ///
  /// In es, this message translates to:
  /// **'PIN cambiado'**
  String get staffPinChanged;

  /// No description provided for @staffDeactivate.
  ///
  /// In es, this message translates to:
  /// **'Dar de baja'**
  String get staffDeactivate;

  /// No description provided for @staffReactivate.
  ///
  /// In es, this message translates to:
  /// **'Reactivar'**
  String get staffReactivate;

  /// No description provided for @staffDeactivateMessage.
  ///
  /// In es, this message translates to:
  /// **'Ya no podrá entrar a ninguna caja ni a la administración y se cierran sus sesiones abiertas. Su historial se conserva y puedes reactivarla después.'**
  String get staffDeactivateMessage;

  /// No description provided for @staffDeactivated.
  ///
  /// In es, this message translates to:
  /// **'Persona dada de baja'**
  String get staffDeactivated;

  /// No description provided for @staffReactivated.
  ///
  /// In es, this message translates to:
  /// **'Persona reactivada'**
  String get staffReactivated;

  /// No description provided for @staffEmailConflict.
  ///
  /// In es, this message translates to:
  /// **'Ese correo ya lo usa otra persona'**
  String get staffEmailConflict;

  /// No description provided for @staffLastOwner.
  ///
  /// In es, this message translates to:
  /// **'No se puede: debe quedar al menos un dueño activo'**
  String get staffLastOwner;

  /// No description provided for @devicesTitle.
  ///
  /// In es, this message translates to:
  /// **'Dispositivos'**
  String get devicesTitle;

  /// No description provided for @deviceNew.
  ///
  /// In es, this message translates to:
  /// **'Nuevo dispositivo'**
  String get deviceNew;

  /// No description provided for @deviceName.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get deviceName;

  /// No description provided for @deviceNameHelp.
  ///
  /// In es, this message translates to:
  /// **'Por ejemplo: Caja 1, Mostrador'**
  String get deviceNameHelp;

  /// No description provided for @deviceNameInvalid.
  ///
  /// In es, this message translates to:
  /// **'Escribe un nombre (máximo 60 caracteres)'**
  String get deviceNameInvalid;

  /// No description provided for @deviceType.
  ///
  /// In es, this message translates to:
  /// **'Tipo'**
  String get deviceType;

  /// No description provided for @deviceTypeTill.
  ///
  /// In es, this message translates to:
  /// **'Caja'**
  String get deviceTypeTill;

  /// No description provided for @deviceTypeProduction.
  ///
  /// In es, this message translates to:
  /// **'Producción'**
  String get deviceTypeProduction;

  /// No description provided for @deviceLastSeen.
  ///
  /// In es, this message translates to:
  /// **'Última conexión'**
  String get deviceLastSeen;

  /// No description provided for @deviceShowRevoked.
  ///
  /// In es, this message translates to:
  /// **'Mostrar revocados'**
  String get deviceShowRevoked;

  /// No description provided for @deviceStatusActive.
  ///
  /// In es, this message translates to:
  /// **'Activo'**
  String get deviceStatusActive;

  /// No description provided for @deviceStatusPending.
  ///
  /// In es, this message translates to:
  /// **'Esperando código'**
  String get deviceStatusPending;

  /// No description provided for @deviceStatusRevoked.
  ///
  /// In es, this message translates to:
  /// **'Revocado'**
  String get deviceStatusRevoked;

  /// No description provided for @deviceBranchRequired.
  ///
  /// In es, this message translates to:
  /// **'Elige la sucursal'**
  String get deviceBranchRequired;

  /// No description provided for @deviceBranchInactive.
  ///
  /// In es, this message translates to:
  /// **'No se pudo registrar: revisa que la sucursal esté activa.'**
  String get deviceBranchInactive;

  /// No description provided for @deviceCreateAndGetCode.
  ///
  /// In es, this message translates to:
  /// **'Registrar y ver código'**
  String get deviceCreateAndGetCode;

  /// No description provided for @deviceNewCode.
  ///
  /// In es, this message translates to:
  /// **'Nuevo código'**
  String get deviceNewCode;

  /// No description provided for @deviceNewCodeMessage.
  ///
  /// In es, this message translates to:
  /// **'El código anterior deja de funcionar.'**
  String get deviceNewCodeMessage;

  /// No description provided for @deviceRevoke.
  ///
  /// In es, this message translates to:
  /// **'Revocar'**
  String get deviceRevoke;

  /// No description provided for @deviceRevokeMessage.
  ///
  /// In es, this message translates to:
  /// **'El dispositivo se desconecta de inmediato y ya no podrá usarse. Para volver a usarlo hay que registrarlo como nuevo.'**
  String get deviceRevokeMessage;

  /// No description provided for @deviceRevoked.
  ///
  /// In es, this message translates to:
  /// **'Dispositivo revocado'**
  String get deviceRevoked;

  /// No description provided for @deviceCopyCode.
  ///
  /// In es, this message translates to:
  /// **'Copiar'**
  String get deviceCopyCode;

  /// No description provided for @deviceCodeDone.
  ///
  /// In es, this message translates to:
  /// **'Ya lo anoté'**
  String get deviceCodeDone;

  /// No description provided for @devicesEmpty.
  ///
  /// In es, this message translates to:
  /// **'No hay dispositivos con estos filtros'**
  String get devicesEmpty;

  /// No description provided for @devicesErrorLoading.
  ///
  /// In es, this message translates to:
  /// **'Error al cargar los dispositivos'**
  String get devicesErrorLoading;

  /// No description provided for @auditTitle.
  ///
  /// In es, this message translates to:
  /// **'Auditoría'**
  String get auditTitle;

  /// No description provided for @auditAction.
  ///
  /// In es, this message translates to:
  /// **'Acción'**
  String get auditAction;

  /// No description provided for @auditAllActions.
  ///
  /// In es, this message translates to:
  /// **'Todas las acciones'**
  String get auditAllActions;

  /// No description provided for @auditPerson.
  ///
  /// In es, this message translates to:
  /// **'Persona'**
  String get auditPerson;

  /// No description provided for @auditAllPeople.
  ///
  /// In es, this message translates to:
  /// **'Todas las personas'**
  String get auditAllPeople;

  /// No description provided for @auditAnyDate.
  ///
  /// In es, this message translates to:
  /// **'Cualquier fecha'**
  String get auditAnyDate;

  /// No description provided for @auditClearDates.
  ///
  /// In es, this message translates to:
  /// **'Quitar fechas'**
  String get auditClearDates;

  /// No description provided for @auditEmpty.
  ///
  /// In es, this message translates to:
  /// **'No hay movimientos con estos filtros'**
  String get auditEmpty;

  /// No description provided for @auditLoadMore.
  ///
  /// In es, this message translates to:
  /// **'Cargar más'**
  String get auditLoadMore;

  /// No description provided for @auditSystem.
  ///
  /// In es, this message translates to:
  /// **'Sistema'**
  String get auditSystem;

  /// No description provided for @auditUnknownPerson.
  ///
  /// In es, this message translates to:
  /// **'Persona desconocida'**
  String get auditUnknownPerson;

  /// No description provided for @auditLoginSuccess.
  ///
  /// In es, this message translates to:
  /// **'Inicio de sesión'**
  String get auditLoginSuccess;

  /// No description provided for @auditLoginFailure.
  ///
  /// In es, this message translates to:
  /// **'Intento fallido de inicio de sesión'**
  String get auditLoginFailure;

  /// No description provided for @auditLocked.
  ///
  /// In es, this message translates to:
  /// **'Cuenta bloqueada por intentos'**
  String get auditLocked;

  /// No description provided for @auditLogout.
  ///
  /// In es, this message translates to:
  /// **'Cierre de sesión'**
  String get auditLogout;

  /// No description provided for @auditApprovalGranted.
  ///
  /// In es, this message translates to:
  /// **'Autorización de gerente concedida'**
  String get auditApprovalGranted;

  /// No description provided for @auditApprovalDenied.
  ///
  /// In es, this message translates to:
  /// **'Autorización de gerente rechazada'**
  String get auditApprovalDenied;

  /// No description provided for @auditStaffCreated.
  ///
  /// In es, this message translates to:
  /// **'Persona agregada'**
  String get auditStaffCreated;

  /// No description provided for @auditStaffUpdated.
  ///
  /// In es, this message translates to:
  /// **'Persona modificada'**
  String get auditStaffUpdated;

  /// No description provided for @auditStaffDeactivated.
  ///
  /// In es, this message translates to:
  /// **'Persona dada de baja'**
  String get auditStaffDeactivated;

  /// No description provided for @auditStaffPinChanged.
  ///
  /// In es, this message translates to:
  /// **'PIN cambiado'**
  String get auditStaffPinChanged;

  /// No description provided for @auditDeviceCreated.
  ///
  /// In es, this message translates to:
  /// **'Dispositivo registrado'**
  String get auditDeviceCreated;

  /// No description provided for @auditDeviceActivated.
  ///
  /// In es, this message translates to:
  /// **'Dispositivo activado'**
  String get auditDeviceActivated;

  /// No description provided for @auditDeviceRevoked.
  ///
  /// In es, this message translates to:
  /// **'Dispositivo revocado'**
  String get auditDeviceRevoked;

  /// No description provided for @auditBranchCreated.
  ///
  /// In es, this message translates to:
  /// **'Sucursal creada'**
  String get auditBranchCreated;

  /// No description provided for @auditBranchUpdated.
  ///
  /// In es, this message translates to:
  /// **'Sucursal modificada'**
  String get auditBranchUpdated;

  /// No description provided for @staffDeactivateTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Dar de baja a {name}?'**
  String staffDeactivateTitle(String name);

  /// No description provided for @staffResetPinTitle.
  ///
  /// In es, this message translates to:
  /// **'Cambiar el PIN de {name}'**
  String staffResetPinTitle(String name);

  /// No description provided for @deviceNewCodeTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Nuevo código para {name}?'**
  String deviceNewCodeTitle(String name);

  /// No description provided for @deviceRevokeTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Revocar {name}?'**
  String deviceRevokeTitle(String name);

  /// No description provided for @deviceCodeTitle.
  ///
  /// In es, this message translates to:
  /// **'Código para {name}'**
  String deviceCodeTitle(String name);

  /// No description provided for @deviceCodeInstructions.
  ///
  /// In es, this message translates to:
  /// **'Escribe este código en la tableta al abrir la app. Vence a las {time} y solo se muestra esta vez.'**
  String deviceCodeInstructions(String time);

  /// No description provided for @auditApprovedBy.
  ///
  /// In es, this message translates to:
  /// **'autorizó {name}'**
  String auditApprovedBy(String name);

  /// No description provided for @settingsAppearance.
  ///
  /// In es, this message translates to:
  /// **'Apariencia'**
  String get settingsAppearance;

  /// No description provided for @settingsAppearanceBreadcrumb.
  ///
  /// In es, this message translates to:
  /// **'Ajustes · Apariencia'**
  String get settingsAppearanceBreadcrumb;

  /// No description provided for @settingsTheme.
  ///
  /// In es, this message translates to:
  /// **'Tema'**
  String get settingsTheme;

  /// No description provided for @settingsThemeEspresso.
  ///
  /// In es, this message translates to:
  /// **'Espresso'**
  String get settingsThemeEspresso;

  /// No description provided for @settingsThemeEspressoDesc.
  ///
  /// In es, this message translates to:
  /// **'Oscuro cálido'**
  String get settingsThemeEspressoDesc;

  /// No description provided for @settingsThemeCrema.
  ///
  /// In es, this message translates to:
  /// **'Crema'**
  String get settingsThemeCrema;

  /// No description provided for @settingsThemeCremaDesc.
  ///
  /// In es, this message translates to:
  /// **'Claro suave'**
  String get settingsThemeCremaDesc;

  /// No description provided for @settingsThemeHighContrast.
  ///
  /// In es, this message translates to:
  /// **'Alto contraste'**
  String get settingsThemeHighContrast;

  /// No description provided for @settingsThemeHighContrastDesc.
  ///
  /// In es, this message translates to:
  /// **'Máxima legibilidad'**
  String get settingsThemeHighContrastDesc;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In es, this message translates to:
  /// **'Automático'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeSystemDesc.
  ///
  /// In es, this message translates to:
  /// **'Sigue al sistema'**
  String get settingsThemeSystemDesc;

  /// No description provided for @settingsAccentColor.
  ///
  /// In es, this message translates to:
  /// **'Color de acento'**
  String get settingsAccentColor;

  /// No description provided for @settingsAccentAmber.
  ///
  /// In es, this message translates to:
  /// **'Ámbar'**
  String get settingsAccentAmber;

  /// No description provided for @settingsAccentWheat.
  ///
  /// In es, this message translates to:
  /// **'Trigo'**
  String get settingsAccentWheat;

  /// No description provided for @settingsAccentTerracotta.
  ///
  /// In es, this message translates to:
  /// **'Terracota'**
  String get settingsAccentTerracotta;

  /// No description provided for @settingsAccentMint.
  ///
  /// In es, this message translates to:
  /// **'Menta'**
  String get settingsAccentMint;

  /// No description provided for @settingsAccentBerry.
  ///
  /// In es, this message translates to:
  /// **'Mora'**
  String get settingsAccentBerry;

  /// No description provided for @settingsTextSize.
  ///
  /// In es, this message translates to:
  /// **'Tamaño de texto'**
  String get settingsTextSize;

  /// No description provided for @settingsTextSizeNormal.
  ///
  /// In es, this message translates to:
  /// **'Normal'**
  String get settingsTextSizeNormal;

  /// No description provided for @settingsTextSizeLarge.
  ///
  /// In es, this message translates to:
  /// **'Grande'**
  String get settingsTextSizeLarge;

  /// No description provided for @settingsTextSizeExtraLarge.
  ///
  /// In es, this message translates to:
  /// **'Muy grande'**
  String get settingsTextSizeExtraLarge;

  /// No description provided for @settingsButtonStyle.
  ///
  /// In es, this message translates to:
  /// **'Estilo de botón de producto'**
  String get settingsButtonStyle;

  /// No description provided for @settingsButtonStylePhotoAndName.
  ///
  /// In es, this message translates to:
  /// **'Foto y nombre'**
  String get settingsButtonStylePhotoAndName;

  /// No description provided for @settingsButtonStyleNameOnly.
  ///
  /// In es, this message translates to:
  /// **'Solo nombre'**
  String get settingsButtonStyleNameOnly;

  /// No description provided for @settingsPreview.
  ///
  /// In es, this message translates to:
  /// **'Vista previa'**
  String get settingsPreview;

  /// No description provided for @settingsPreviewProductName.
  ///
  /// In es, this message translates to:
  /// **'Concha de vainilla'**
  String get settingsPreviewProductName;

  /// No description provided for @settingsPreviewProductPrice.
  ///
  /// In es, this message translates to:
  /// **'\$15.00'**
  String get settingsPreviewProductPrice;

  /// No description provided for @settingsPreviewSampleButton.
  ///
  /// In es, this message translates to:
  /// **'Botón de muestra'**
  String get settingsPreviewSampleButton;

  /// No description provided for @settingsSaved.
  ///
  /// In es, this message translates to:
  /// **'Ajustes guardados'**
  String get settingsSaved;

  /// No description provided for @catalogTitle.
  ///
  /// In es, this message translates to:
  /// **'Catálogo'**
  String get catalogTitle;

  /// No description provided for @catalogTabProducts.
  ///
  /// In es, this message translates to:
  /// **'Productos'**
  String get catalogTabProducts;

  /// No description provided for @catalogTabCategories.
  ///
  /// In es, this message translates to:
  /// **'Categorías'**
  String get catalogTabCategories;

  /// No description provided for @catalogTabTaxes.
  ///
  /// In es, this message translates to:
  /// **'Impuestos'**
  String get catalogTabTaxes;

  /// No description provided for @catalogSearchHint.
  ///
  /// In es, this message translates to:
  /// **'Buscar por nombre, SKU o código de barras'**
  String get catalogSearchHint;

  /// No description provided for @catalogAllCategories.
  ///
  /// In es, this message translates to:
  /// **'Todas las categorías'**
  String get catalogAllCategories;

  /// No description provided for @catalogShowInactive.
  ///
  /// In es, this message translates to:
  /// **'Mostrar inactivos'**
  String get catalogShowInactive;

  /// No description provided for @catalogNewProduct.
  ///
  /// In es, this message translates to:
  /// **'Nuevo producto'**
  String get catalogNewProduct;

  /// No description provided for @catalogEditProduct.
  ///
  /// In es, this message translates to:
  /// **'Editar producto'**
  String get catalogEditProduct;

  /// No description provided for @catalogNoProducts.
  ///
  /// In es, this message translates to:
  /// **'No hay productos con estos filtros'**
  String get catalogNoProducts;

  /// No description provided for @catalogErrorLoading.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar el catálogo'**
  String get catalogErrorLoading;

  /// No description provided for @catalogInactive.
  ///
  /// In es, this message translates to:
  /// **'Inactivo'**
  String get catalogInactive;

  /// No description provided for @catalogVariantCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 variante} other{{count} variantes}}'**
  String catalogVariantCount(int count);

  /// No description provided for @catalogNewCategory.
  ///
  /// In es, this message translates to:
  /// **'Nueva categoría'**
  String get catalogNewCategory;

  /// No description provided for @catalogEditCategory.
  ///
  /// In es, this message translates to:
  /// **'Editar categoría'**
  String get catalogEditCategory;

  /// No description provided for @catalogNoCategories.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay categorías'**
  String get catalogNoCategories;

  /// No description provided for @catalogCategoryName.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la categoría'**
  String get catalogCategoryName;

  /// No description provided for @catalogCategoryColor.
  ///
  /// In es, this message translates to:
  /// **'Color'**
  String get catalogCategoryColor;

  /// No description provided for @catalogCategoryNoColor.
  ///
  /// In es, this message translates to:
  /// **'Sin color'**
  String get catalogCategoryNoColor;

  /// No description provided for @catalogMoveUp.
  ///
  /// In es, this message translates to:
  /// **'Subir'**
  String get catalogMoveUp;

  /// No description provided for @catalogMoveDown.
  ///
  /// In es, this message translates to:
  /// **'Bajar'**
  String get catalogMoveDown;

  /// No description provided for @catalogActive.
  ///
  /// In es, this message translates to:
  /// **'Activo'**
  String get catalogActive;

  /// No description provided for @catalogNewTaxRate.
  ///
  /// In es, this message translates to:
  /// **'Nuevo impuesto'**
  String get catalogNewTaxRate;

  /// No description provided for @catalogEditTaxRate.
  ///
  /// In es, this message translates to:
  /// **'Editar impuesto'**
  String get catalogEditTaxRate;

  /// No description provided for @catalogTaxKind.
  ///
  /// In es, this message translates to:
  /// **'Tipo'**
  String get catalogTaxKind;

  /// No description provided for @catalogTaxName.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get catalogTaxName;

  /// No description provided for @catalogTaxRatePercent.
  ///
  /// In es, this message translates to:
  /// **'Tasa (%)'**
  String get catalogTaxRatePercent;

  /// No description provided for @catalogTaxRateInvalid.
  ///
  /// In es, this message translates to:
  /// **'Escribe una tasa entre 0 y 100'**
  String get catalogTaxRateInvalid;

  /// No description provided for @catalogTaxInUse.
  ///
  /// In es, this message translates to:
  /// **'Este impuesto lo usan productos; cámbialos antes de desactivarlo'**
  String get catalogTaxInUse;

  /// No description provided for @catalogTaxPlaceholderNote.
  ///
  /// In es, this message translates to:
  /// **'Las tasas son provisionales hasta que el contador las confirme.'**
  String get catalogTaxPlaceholderNote;

  /// No description provided for @catalogProductName.
  ///
  /// In es, this message translates to:
  /// **'Nombre del producto'**
  String get catalogProductName;

  /// No description provided for @catalogProductCategory.
  ///
  /// In es, this message translates to:
  /// **'Categoría'**
  String get catalogProductCategory;

  /// No description provided for @catalogProductUnit.
  ///
  /// In es, this message translates to:
  /// **'Unidad'**
  String get catalogProductUnit;

  /// No description provided for @catalogUnitPiece.
  ///
  /// In es, this message translates to:
  /// **'Pieza'**
  String get catalogUnitPiece;

  /// No description provided for @catalogUnitKg.
  ///
  /// In es, this message translates to:
  /// **'Kilo'**
  String get catalogUnitKg;

  /// No description provided for @catalogUnitPackage.
  ///
  /// In es, this message translates to:
  /// **'Paquete'**
  String get catalogUnitPackage;

  /// No description provided for @catalogProductDescription.
  ///
  /// In es, this message translates to:
  /// **'Descripción (opcional)'**
  String get catalogProductDescription;

  /// No description provided for @catalogIva.
  ///
  /// In es, this message translates to:
  /// **'IVA'**
  String get catalogIva;

  /// No description provided for @catalogIeps.
  ///
  /// In es, this message translates to:
  /// **'IEPS'**
  String get catalogIeps;

  /// No description provided for @catalogNoIeps.
  ///
  /// In es, this message translates to:
  /// **'Sin IEPS'**
  String get catalogNoIeps;

  /// No description provided for @catalogPhoto.
  ///
  /// In es, this message translates to:
  /// **'Foto'**
  String get catalogPhoto;

  /// No description provided for @catalogPhotoChoose.
  ///
  /// In es, this message translates to:
  /// **'Elegir foto'**
  String get catalogPhotoChoose;

  /// No description provided for @catalogPhotoRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar foto'**
  String get catalogPhotoRemove;

  /// No description provided for @catalogPhotoNone.
  ///
  /// In es, this message translates to:
  /// **'Sin foto'**
  String get catalogPhotoNone;

  /// No description provided for @catalogDayOld.
  ///
  /// In es, this message translates to:
  /// **'Pan del día anterior'**
  String get catalogDayOld;

  /// No description provided for @catalogDayOldDiscountDays.
  ///
  /// In es, this message translates to:
  /// **'Descuento después de (días)'**
  String get catalogDayOldDiscountDays;

  /// No description provided for @catalogDayOldDiscountPercent.
  ///
  /// In es, this message translates to:
  /// **'Descuento (%)'**
  String get catalogDayOldDiscountPercent;

  /// No description provided for @catalogDayOldWasteDays.
  ///
  /// In es, this message translates to:
  /// **'Merma después de (días)'**
  String get catalogDayOldWasteDays;

  /// No description provided for @catalogDayOldPair.
  ///
  /// In es, this message translates to:
  /// **'Escribe los días y el porcentaje de descuento juntos, o deja ambos vacíos'**
  String get catalogDayOldPair;

  /// No description provided for @catalogDayOldWasteAfter.
  ///
  /// In es, this message translates to:
  /// **'Los días de merma deben ser más que los días de descuento'**
  String get catalogDayOldWasteAfter;

  /// No description provided for @catalogDayOldInvalid.
  ///
  /// In es, this message translates to:
  /// **'Escribe un número entero'**
  String get catalogDayOldInvalid;

  /// No description provided for @catalogVariants.
  ///
  /// In es, this message translates to:
  /// **'Variantes'**
  String get catalogVariants;

  /// No description provided for @catalogAddVariant.
  ///
  /// In es, this message translates to:
  /// **'Agregar variante'**
  String get catalogAddVariant;

  /// No description provided for @catalogRemoveVariant.
  ///
  /// In es, this message translates to:
  /// **'Quitar variante'**
  String get catalogRemoveVariant;

  /// No description provided for @catalogVariantName.
  ///
  /// In es, this message translates to:
  /// **'Variante'**
  String get catalogVariantName;

  /// No description provided for @catalogVariantPrice.
  ///
  /// In es, this message translates to:
  /// **'Precio'**
  String get catalogVariantPrice;

  /// No description provided for @catalogVariantSku.
  ///
  /// In es, this message translates to:
  /// **'SKU'**
  String get catalogVariantSku;

  /// No description provided for @catalogVariantBarcode.
  ///
  /// In es, this message translates to:
  /// **'Código de barras'**
  String get catalogVariantBarcode;

  /// No description provided for @catalogBranchPrice.
  ///
  /// In es, this message translates to:
  /// **'Precio en {branch}'**
  String catalogBranchPrice(String branch);

  /// No description provided for @catalogBranchPriceHint.
  ///
  /// In es, this message translates to:
  /// **'Igual que el precio base'**
  String get catalogBranchPriceHint;

  /// No description provided for @catalogNeedsVariant.
  ///
  /// In es, this message translates to:
  /// **'El producto necesita al menos una variante'**
  String get catalogNeedsVariant;

  /// No description provided for @catalogRequired.
  ///
  /// In es, this message translates to:
  /// **'Obligatorio'**
  String get catalogRequired;

  /// No description provided for @catalogPriceInvalid.
  ///
  /// In es, this message translates to:
  /// **'Escribe un precio como 12.50'**
  String get catalogPriceInvalid;

  /// No description provided for @catalogTaxSplit.
  ///
  /// In es, this message translates to:
  /// **'Base {base} · IEPS {ieps} · IVA {iva}'**
  String catalogTaxSplit(String base, String ieps, String iva);

  /// No description provided for @catalogSkuInUse.
  ///
  /// In es, this message translates to:
  /// **'Ese SKU ya lo usa otra variante'**
  String get catalogSkuInUse;

  /// No description provided for @catalogBarcodeInUse.
  ///
  /// In es, this message translates to:
  /// **'Ese código de barras ya lo usa otra variante'**
  String get catalogBarcodeInUse;

  /// No description provided for @catalogNameInUse.
  ///
  /// In es, this message translates to:
  /// **'Ya existe una categoría activa con ese nombre'**
  String get catalogNameInUse;

  /// No description provided for @catalogNeedsActiveVariant.
  ///
  /// In es, this message translates to:
  /// **'Un producto activo necesita al menos una variante activa'**
  String get catalogNeedsActiveVariant;

  /// No description provided for @catalogSaved.
  ///
  /// In es, this message translates to:
  /// **'Producto guardado'**
  String get catalogSaved;

  /// No description provided for @catalogCategorySaved.
  ///
  /// In es, this message translates to:
  /// **'Categoría guardada'**
  String get catalogCategorySaved;

  /// No description provided for @catalogTaxSaved.
  ///
  /// In es, this message translates to:
  /// **'Impuesto guardado'**
  String get catalogTaxSaved;

  /// No description provided for @catalogPhotoUploadFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo subir la foto. Usa una imagen JPG, PNG o WebP de hasta 5 MB.'**
  String get catalogPhotoUploadFailed;

  /// No description provided for @catalogProductSubtitle.
  ///
  /// In es, this message translates to:
  /// **'{category} · {variants}'**
  String catalogProductSubtitle(String category, String variants);

  /// No description provided for @catalogTaxSubtitle.
  ///
  /// In es, this message translates to:
  /// **'{kind} · {rate}%'**
  String catalogTaxSubtitle(String kind, String rate);

  /// No description provided for @navSync.
  ///
  /// In es, this message translates to:
  /// **'Sincronización'**
  String get navSync;

  /// No description provided for @syncAdminDevicesTitle.
  ///
  /// In es, this message translates to:
  /// **'Dispositivos y última sincronización'**
  String get syncAdminDevicesTitle;

  /// No description provided for @syncAdminDeviceLastSync.
  ///
  /// In es, this message translates to:
  /// **'Última sincronización: {when}'**
  String syncAdminDeviceLastSync(String when);

  /// No description provided for @syncAdminDeviceNever.
  ///
  /// In es, this message translates to:
  /// **'Todavía no se ha sincronizado'**
  String get syncAdminDeviceNever;

  /// No description provided for @syncAdminQuarantineTitle.
  ///
  /// In es, this message translates to:
  /// **'Registros en cuarentena'**
  String get syncAdminQuarantineTitle;

  /// No description provided for @syncAdminQuarantineHelp.
  ///
  /// In es, this message translates to:
  /// **'Registros que una caja envió y el servidor no pudo aplicar. Marcarlos como resueltos no los vuelve a aplicar.'**
  String get syncAdminQuarantineHelp;

  /// No description provided for @syncAdminFilterOpen.
  ///
  /// In es, this message translates to:
  /// **'Abiertos'**
  String get syncAdminFilterOpen;

  /// No description provided for @syncAdminFilterResolved.
  ///
  /// In es, this message translates to:
  /// **'Resueltos'**
  String get syncAdminFilterResolved;

  /// No description provided for @syncAdminFilterAll.
  ///
  /// In es, this message translates to:
  /// **'Todos'**
  String get syncAdminFilterAll;

  /// No description provided for @syncAdminEmpty.
  ///
  /// In es, this message translates to:
  /// **'No hay registros en cuarentena'**
  String get syncAdminEmpty;

  /// No description provided for @syncAdminEntrySubtitle.
  ///
  /// In es, this message translates to:
  /// **'{device} · ocurrió {occurred} · recibido {received}'**
  String syncAdminEntrySubtitle(
    String device,
    String occurred,
    String received,
  );

  /// No description provided for @syncAdminUnknownDevice.
  ///
  /// In es, this message translates to:
  /// **'Dispositivo desconocido'**
  String get syncAdminUnknownDevice;

  /// No description provided for @syncAdminErrorLine.
  ///
  /// In es, this message translates to:
  /// **'{code}: {message}'**
  String syncAdminErrorLine(String code, String message);

  /// No description provided for @syncAdminResolvedLine.
  ///
  /// In es, this message translates to:
  /// **'Resuelto el {when}: {note}'**
  String syncAdminResolvedLine(String when, String note);

  /// No description provided for @syncAdminResolve.
  ///
  /// In es, this message translates to:
  /// **'Marcar resuelto'**
  String get syncAdminResolve;

  /// No description provided for @syncAdminResolveTitle.
  ///
  /// In es, this message translates to:
  /// **'Marcar registro como resuelto'**
  String get syncAdminResolveTitle;

  /// No description provided for @syncAdminResolveHelp.
  ///
  /// In es, this message translates to:
  /// **'El registro no se vuelve a aplicar. Anota qué se hizo con él.'**
  String get syncAdminResolveHelp;

  /// No description provided for @syncAdminNote.
  ///
  /// In es, this message translates to:
  /// **'Nota'**
  String get syncAdminNote;

  /// No description provided for @syncAdminNoteRequired.
  ///
  /// In es, this message translates to:
  /// **'Escribe una nota'**
  String get syncAdminNoteRequired;

  /// No description provided for @syncAdminResolved.
  ///
  /// In es, this message translates to:
  /// **'Registro marcado como resuelto'**
  String get syncAdminResolved;

  /// No description provided for @syncAdminAlreadyResolved.
  ///
  /// In es, this message translates to:
  /// **'Este registro ya estaba resuelto'**
  String get syncAdminAlreadyResolved;

  /// No description provided for @syncAdminLoadMore.
  ///
  /// In es, this message translates to:
  /// **'Cargar más'**
  String get syncAdminLoadMore;

  /// No description provided for @gridAll.
  ///
  /// In es, this message translates to:
  /// **'Todo'**
  String get gridAll;

  /// No description provided for @gridSearchHint.
  ///
  /// In es, this message translates to:
  /// **'Buscar por nombre, SKU o código'**
  String get gridSearchHint;

  /// No description provided for @gridEmpty.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay productos en esta caja'**
  String get gridEmpty;

  /// No description provided for @gridRefresh.
  ///
  /// In es, this message translates to:
  /// **'Sincronizar'**
  String get gridRefresh;

  /// No description provided for @gridNoMatches.
  ///
  /// In es, this message translates to:
  /// **'Ningún producto coincide'**
  String get gridNoMatches;

  /// No description provided for @gridPriceFrom.
  ///
  /// In es, this message translates to:
  /// **'Desde {price}'**
  String gridPriceFrom(String price);

  /// No description provided for @syncOnline.
  ///
  /// In es, this message translates to:
  /// **'En línea'**
  String get syncOnline;

  /// No description provided for @syncOffline.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión'**
  String get syncOffline;

  /// No description provided for @syncWaiting.
  ///
  /// In es, this message translates to:
  /// **'{count} en espera'**
  String syncWaiting(int count);

  /// No description provided for @syncTitle.
  ///
  /// In es, this message translates to:
  /// **'Sincronización'**
  String get syncTitle;

  /// No description provided for @syncWaitingCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Nada en espera} =1{1 registro en espera} other{{count} registros en espera}}'**
  String syncWaitingCount(int count);

  /// No description provided for @syncQuarantinedCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Ningún registro en cuarentena} =1{1 registro en cuarentena} other{{count} registros en cuarentena}}'**
  String syncQuarantinedCount(int count);

  /// No description provided for @syncQuarantinedHelp.
  ///
  /// In es, this message translates to:
  /// **'El servidor no pudo aplicar estos registros. El dueño los revisa en el panel, en Sincronización.'**
  String get syncQuarantinedHelp;

  /// No description provided for @syncNow.
  ///
  /// In es, this message translates to:
  /// **'Sincronizar ahora'**
  String get syncNow;

  /// No description provided for @syncDone.
  ///
  /// In es, this message translates to:
  /// **'Sincronizado'**
  String get syncDone;

  /// No description provided for @syncFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo conectar con el servidor; se reintentará solo'**
  String get syncFailed;

  /// No description provided for @saleTicketTitle.
  ///
  /// In es, this message translates to:
  /// **'Ticket'**
  String get saleTicketTitle;

  /// No description provided for @saleTicketEmpty.
  ///
  /// In es, this message translates to:
  /// **'Toca un producto para agregarlo'**
  String get saleTicketEmpty;

  /// No description provided for @saleClear.
  ///
  /// In es, this message translates to:
  /// **'Vaciar ticket'**
  String get saleClear;

  /// No description provided for @saleClearTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Vaciar el ticket?'**
  String get saleClearTitle;

  /// No description provided for @saleClearBody.
  ///
  /// In es, this message translates to:
  /// **'Se quitarán {count} productos sin cobrar. Queda registrado.'**
  String saleClearBody(int count);

  /// No description provided for @saleClearConfirm.
  ///
  /// In es, this message translates to:
  /// **'Vaciar'**
  String get saleClearConfirm;

  /// No description provided for @saleLineQuantityPrice.
  ///
  /// In es, this message translates to:
  /// **'{quantity} × {price}'**
  String saleLineQuantityPrice(int quantity, String price);

  /// No description provided for @saleSubtotal.
  ///
  /// In es, this message translates to:
  /// **'Subtotal'**
  String get saleSubtotal;

  /// No description provided for @saleDiscounts.
  ///
  /// In es, this message translates to:
  /// **'Descuentos'**
  String get saleDiscounts;

  /// No description provided for @saleTotal.
  ///
  /// In es, this message translates to:
  /// **'Total'**
  String get saleTotal;

  /// No description provided for @saleDiscountButton.
  ///
  /// In es, this message translates to:
  /// **'Descuento'**
  String get saleDiscountButton;

  /// No description provided for @salePay.
  ///
  /// In es, this message translates to:
  /// **'Cobrar'**
  String get salePay;

  /// No description provided for @saleLineTitle.
  ///
  /// In es, this message translates to:
  /// **'{product} · {variant}'**
  String saleLineTitle(String product, String variant);

  /// No description provided for @saleLineRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar'**
  String get saleLineRemove;

  /// No description provided for @saleLineDiscount.
  ///
  /// In es, this message translates to:
  /// **'Descuento a esta línea'**
  String get saleLineDiscount;

  /// No description provided for @saleLineDone.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get saleLineDone;

  /// No description provided for @saleNoFolio.
  ///
  /// In es, this message translates to:
  /// **'Esta caja aún no tiene folio. Sincronízala con el servidor una vez para poder cobrar.'**
  String get saleNoFolio;

  /// No description provided for @saleDiscountLineTitle.
  ///
  /// In es, this message translates to:
  /// **'Descuento: {name}'**
  String saleDiscountLineTitle(String name);

  /// No description provided for @saleDiscountTicketTitle.
  ///
  /// In es, this message translates to:
  /// **'Descuento al ticket'**
  String get saleDiscountTicketTitle;

  /// No description provided for @saleDiscountPercent.
  ///
  /// In es, this message translates to:
  /// **'%'**
  String get saleDiscountPercent;

  /// No description provided for @saleDiscountAmount.
  ///
  /// In es, this message translates to:
  /// **'\$'**
  String get saleDiscountAmount;

  /// No description provided for @saleDiscountValuePercent.
  ///
  /// In es, this message translates to:
  /// **'Porcentaje'**
  String get saleDiscountValuePercent;

  /// No description provided for @saleDiscountValueAmount.
  ///
  /// In es, this message translates to:
  /// **'Monto en pesos'**
  String get saleDiscountValueAmount;

  /// No description provided for @saleDiscountPreview.
  ///
  /// In es, this message translates to:
  /// **'Descuenta {amount}'**
  String saleDiscountPreview(String amount);

  /// No description provided for @saleDiscountReason.
  ///
  /// In es, this message translates to:
  /// **'Motivo'**
  String get saleDiscountReason;

  /// No description provided for @saleReasonFrequent.
  ///
  /// In es, this message translates to:
  /// **'Cliente frecuente'**
  String get saleReasonFrequent;

  /// No description provided for @saleReasonDamaged.
  ///
  /// In es, this message translates to:
  /// **'Producto dañado'**
  String get saleReasonDamaged;

  /// No description provided for @saleReasonPromotion.
  ///
  /// In es, this message translates to:
  /// **'Promoción'**
  String get saleReasonPromotion;

  /// No description provided for @saleReasonOther.
  ///
  /// In es, this message translates to:
  /// **'Otro'**
  String get saleReasonOther;

  /// No description provided for @saleDiscountNote.
  ///
  /// In es, this message translates to:
  /// **'Nota'**
  String get saleDiscountNote;

  /// No description provided for @saleDiscountNoteRequired.
  ///
  /// In es, this message translates to:
  /// **'Escribe una nota para el motivo Otro'**
  String get saleDiscountNoteRequired;

  /// No description provided for @saleDiscountInvalid.
  ///
  /// In es, this message translates to:
  /// **'Escribe un descuento válido que no pase del importe'**
  String get saleDiscountInvalid;

  /// No description provided for @saleDiscountOverLimit.
  ///
  /// In es, this message translates to:
  /// **'Más de {limit} necesita la autorización de un gerente'**
  String saleDiscountOverLimit(String limit);

  /// No description provided for @saleDiscountApprovalNeeded.
  ///
  /// In es, this message translates to:
  /// **'Sin la autorización de un gerente no se puede aplicar este descuento'**
  String get saleDiscountApprovalNeeded;

  /// No description provided for @saleDiscountApply.
  ///
  /// In es, this message translates to:
  /// **'Aplicar'**
  String get saleDiscountApply;

  /// No description provided for @saleDiscountRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar descuento'**
  String get saleDiscountRemove;

  /// No description provided for @saleDiscountTicketLabel.
  ///
  /// In es, this message translates to:
  /// **'Descuento al ticket'**
  String get saleDiscountTicketLabel;

  /// No description provided for @salePaymentTitle.
  ///
  /// In es, this message translates to:
  /// **'Cobrar en efectivo'**
  String get salePaymentTitle;

  /// No description provided for @salePaymentTotal.
  ///
  /// In es, this message translates to:
  /// **'Total a cobrar'**
  String get salePaymentTotal;

  /// No description provided for @salePaymentReceived.
  ///
  /// In es, this message translates to:
  /// **'Recibido'**
  String get salePaymentReceived;

  /// No description provided for @salePaymentExact.
  ///
  /// In es, this message translates to:
  /// **'Exacto'**
  String get salePaymentExact;

  /// No description provided for @salePaymentChange.
  ///
  /// In es, this message translates to:
  /// **'Cambio'**
  String get salePaymentChange;

  /// No description provided for @salePaymentMissing.
  ///
  /// In es, this message translates to:
  /// **'Faltan {amount}'**
  String salePaymentMissing(String amount);

  /// No description provided for @salePaymentFinish.
  ///
  /// In es, this message translates to:
  /// **'Finalizar'**
  String get salePaymentFinish;

  /// No description provided for @salePaymentFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar la venta. Inténtalo de nuevo.'**
  String get salePaymentFailed;

  /// No description provided for @receiptTitle.
  ///
  /// In es, this message translates to:
  /// **'Venta registrada'**
  String get receiptTitle;

  /// No description provided for @receiptFolio.
  ///
  /// In es, this message translates to:
  /// **'Folio {folio}'**
  String receiptFolio(String folio);

  /// No description provided for @receiptCashier.
  ///
  /// In es, this message translates to:
  /// **'Atendió: {name}'**
  String receiptCashier(String name);

  /// No description provided for @receiptTaxIncluded.
  ///
  /// In es, this message translates to:
  /// **'IVA incluido'**
  String get receiptTaxIncluded;

  /// No description provided for @receiptTaxLine.
  ///
  /// In es, this message translates to:
  /// **'{kind} {rate}: base {base}, impuesto {tax}'**
  String receiptTaxLine(String kind, String rate, String base, String tax);

  /// No description provided for @receiptReceived.
  ///
  /// In es, this message translates to:
  /// **'Recibido'**
  String get receiptReceived;

  /// No description provided for @receiptChange.
  ///
  /// In es, this message translates to:
  /// **'Cambio'**
  String get receiptChange;

  /// No description provided for @receiptNewSale.
  ///
  /// In es, this message translates to:
  /// **'Nueva venta'**
  String get receiptNewSale;

  /// No description provided for @saleDiscountReasonRequired.
  ///
  /// In es, this message translates to:
  /// **'Elige un motivo'**
  String get saleDiscountReasonRequired;

  /// No description provided for @receiptLineDiscountPercent.
  ///
  /// In es, this message translates to:
  /// **'Descuento {percent}'**
  String receiptLineDiscountPercent(String percent);

  /// No description provided for @saleChooseVariantTitle.
  ///
  /// In es, this message translates to:
  /// **'{product}: elige la presentación'**
  String saleChooseVariantTitle(String product);

  /// No description provided for @saleHold.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get saleHold;

  /// No description provided for @saleHoldTitle.
  ///
  /// In es, this message translates to:
  /// **'Guardar ticket'**
  String get saleHoldTitle;

  /// No description provided for @saleHoldName.
  ///
  /// In es, this message translates to:
  /// **'Nombre (opcional)'**
  String get saleHoldName;

  /// No description provided for @saleHoldNameHint.
  ///
  /// In es, this message translates to:
  /// **'Por ejemplo: Señora del rebozo'**
  String get saleHoldNameHint;

  /// No description provided for @saleHeldOpen.
  ///
  /// In es, this message translates to:
  /// **'En espera ({count})'**
  String saleHeldOpen(int count);

  /// No description provided for @saleHeldTitle.
  ///
  /// In es, this message translates to:
  /// **'Tickets en espera'**
  String get saleHeldTitle;

  /// No description provided for @saleHeldEmpty.
  ///
  /// In es, this message translates to:
  /// **'No hay tickets en espera'**
  String get saleHeldEmpty;

  /// No description provided for @saleHeldUnnamed.
  ///
  /// In es, this message translates to:
  /// **'Ticket sin nombre'**
  String get saleHeldUnnamed;

  /// No description provided for @saleHeldSubtitle.
  ///
  /// In es, this message translates to:
  /// **'{time} · {count} productos · {total}'**
  String saleHeldSubtitle(String time, int count, String total);

  /// No description provided for @saleHeldResume.
  ///
  /// In es, this message translates to:
  /// **'Retomar'**
  String get saleHeldResume;

  /// No description provided for @saleHeldDiscard.
  ///
  /// In es, this message translates to:
  /// **'Descartar'**
  String get saleHeldDiscard;

  /// No description provided for @saleHeldBusy.
  ///
  /// In es, this message translates to:
  /// **'Cobra o guarda el ticket actual antes de retomar otro'**
  String get saleHeldBusy;

  /// No description provided for @saleMenu.
  ///
  /// In es, this message translates to:
  /// **'Más opciones'**
  String get saleMenu;

  /// No description provided for @saleMenuRefund.
  ///
  /// In es, this message translates to:
  /// **'Devolución'**
  String get saleMenuRefund;

  /// No description provided for @saleMenuVoid.
  ///
  /// In es, this message translates to:
  /// **'Cancelar venta'**
  String get saleMenuVoid;

  /// No description provided for @refundFolio.
  ///
  /// In es, this message translates to:
  /// **'Folio del ticket'**
  String get refundFolio;

  /// No description provided for @refundFolioHint.
  ///
  /// In es, this message translates to:
  /// **'Por ejemplo: SUC1-02-000153'**
  String get refundFolioHint;

  /// No description provided for @refundSearch.
  ///
  /// In es, this message translates to:
  /// **'Buscar'**
  String get refundSearch;

  /// No description provided for @refundNotFound.
  ///
  /// In es, this message translates to:
  /// **'No se encontró esa venta. Sin conexión solo se encuentran las ventas de esta caja.'**
  String get refundNotFound;

  /// No description provided for @refundSaleTitle.
  ///
  /// In es, this message translates to:
  /// **'Venta {folio}'**
  String refundSaleTitle(String folio);

  /// No description provided for @refundLineUnits.
  ///
  /// In es, this message translates to:
  /// **'{left} de {quantity} por devolver'**
  String refundLineUnits(int left, int quantity);

  /// No description provided for @refundRestock.
  ///
  /// In es, this message translates to:
  /// **'Vuelve al inventario'**
  String get refundRestock;

  /// No description provided for @refundReason.
  ///
  /// In es, this message translates to:
  /// **'Motivo'**
  String get refundReason;

  /// No description provided for @refundReasonCustomerReturn.
  ///
  /// In es, this message translates to:
  /// **'El cliente lo devolvió'**
  String get refundReasonCustomerReturn;

  /// No description provided for @refundReasonWrongItem.
  ///
  /// In es, this message translates to:
  /// **'Producto equivocado'**
  String get refundReasonWrongItem;

  /// No description provided for @refundReasonQuality.
  ///
  /// In es, this message translates to:
  /// **'Calidad'**
  String get refundReasonQuality;

  /// No description provided for @refundReasonCashierError.
  ///
  /// In es, this message translates to:
  /// **'Error de cobro'**
  String get refundReasonCashierError;

  /// No description provided for @refundReasonOther.
  ///
  /// In es, this message translates to:
  /// **'Otro'**
  String get refundReasonOther;

  /// No description provided for @refundNote.
  ///
  /// In es, this message translates to:
  /// **'Nota'**
  String get refundNote;

  /// No description provided for @refundNoteRequired.
  ///
  /// In es, this message translates to:
  /// **'Escribe una nota para el motivo Otro'**
  String get refundNoteRequired;

  /// No description provided for @refundReasonRequired.
  ///
  /// In es, this message translates to:
  /// **'Elige un motivo'**
  String get refundReasonRequired;

  /// No description provided for @refundNothing.
  ///
  /// In es, this message translates to:
  /// **'Elige al menos una pieza'**
  String get refundNothing;

  /// No description provided for @refundGiveBack.
  ///
  /// In es, this message translates to:
  /// **'Entregar {amount} al cliente'**
  String refundGiveBack(String amount);

  /// No description provided for @refundConfirm.
  ///
  /// In es, this message translates to:
  /// **'Devolver'**
  String get refundConfirm;

  /// No description provided for @voidConfirm.
  ///
  /// In es, this message translates to:
  /// **'Cancelar venta'**
  String get voidConfirm;

  /// No description provided for @refundApprovalNeeded.
  ///
  /// In es, this message translates to:
  /// **'Sin la autorización de un gerente no se puede hacer'**
  String get refundApprovalNeeded;

  /// No description provided for @refundTooMany.
  ///
  /// In es, this message translates to:
  /// **'En la línea {lineNo} solo quedan {left} piezas'**
  String refundTooMany(int lineNo, int left);

  /// No description provided for @voidOtherTill.
  ///
  /// In es, this message translates to:
  /// **'Solo se puede cancelar en la caja que hizo la venta'**
  String get voidOtherTill;

  /// No description provided for @voidOtherDay.
  ///
  /// In es, this message translates to:
  /// **'Solo se puede cancelar el mismo día de la venta'**
  String get voidOtherDay;

  /// No description provided for @voidAlreadyReturned.
  ///
  /// In es, this message translates to:
  /// **'Esta venta ya no tiene piezas por devolver'**
  String get voidAlreadyReturned;

  /// No description provided for @refundAlreadyReturned.
  ///
  /// In es, this message translates to:
  /// **'Esta venta ya se devolvió completa'**
  String get refundAlreadyReturned;

  /// No description provided for @refundDoneTitle.
  ///
  /// In es, this message translates to:
  /// **'Devolución registrada'**
  String get refundDoneTitle;

  /// No description provided for @voidDoneTitle.
  ///
  /// In es, this message translates to:
  /// **'Venta cancelada'**
  String get voidDoneTitle;

  /// No description provided for @salesTitle.
  ///
  /// In es, this message translates to:
  /// **'Ventas'**
  String get salesTitle;

  /// No description provided for @salesFolioSearch.
  ///
  /// In es, this message translates to:
  /// **'Buscar folio'**
  String get salesFolioSearch;

  /// No description provided for @salesEmpty.
  ///
  /// In es, this message translates to:
  /// **'No hay ventas con estos filtros'**
  String get salesEmpty;

  /// No description provided for @salesLoadMore.
  ///
  /// In es, this message translates to:
  /// **'Cargar más'**
  String get salesLoadMore;

  /// No description provided for @salesShownSummary.
  ///
  /// In es, this message translates to:
  /// **'{count} ventas mostradas · cobrado {total} · devuelto {refunded}'**
  String salesShownSummary(int count, String total, String refunded);

  /// No description provided for @salesForbidden.
  ///
  /// In es, this message translates to:
  /// **'No tienes acceso a las ventas de esa sucursal'**
  String get salesForbidden;

  /// No description provided for @salesColFolio.
  ///
  /// In es, this message translates to:
  /// **'Folio'**
  String get salesColFolio;

  /// No description provided for @salesColDate.
  ///
  /// In es, this message translates to:
  /// **'Fecha'**
  String get salesColDate;

  /// No description provided for @salesColCashier.
  ///
  /// In es, this message translates to:
  /// **'Atendió'**
  String get salesColCashier;

  /// No description provided for @salesColStatus.
  ///
  /// In es, this message translates to:
  /// **'Estado'**
  String get salesColStatus;

  /// No description provided for @salesColItems.
  ///
  /// In es, this message translates to:
  /// **'Renglones'**
  String get salesColItems;

  /// No description provided for @salesColTotal.
  ///
  /// In es, this message translates to:
  /// **'Total'**
  String get salesColTotal;

  /// No description provided for @salesColRefunded.
  ///
  /// In es, this message translates to:
  /// **'Devuelto'**
  String get salesColRefunded;

  /// No description provided for @salesStatusCompleted.
  ///
  /// In es, this message translates to:
  /// **'Completada'**
  String get salesStatusCompleted;

  /// No description provided for @salesStatusPartiallyRefunded.
  ///
  /// In es, this message translates to:
  /// **'Devolución parcial'**
  String get salesStatusPartiallyRefunded;

  /// No description provided for @salesStatusRefunded.
  ///
  /// In es, this message translates to:
  /// **'Devuelta'**
  String get salesStatusRefunded;

  /// No description provided for @salesStatusVoided.
  ///
  /// In es, this message translates to:
  /// **'Cancelada'**
  String get salesStatusVoided;

  /// No description provided for @salesDetailTitle.
  ///
  /// In es, this message translates to:
  /// **'Venta {folio}'**
  String salesDetailTitle(String folio);

  /// No description provided for @salesDetailMeta.
  ///
  /// In es, this message translates to:
  /// **'{date} · {branch} · {device} · atendió {cashier}'**
  String salesDetailMeta(
    String date,
    String branch,
    String device,
    String cashier,
  );

  /// No description provided for @salesDetailLines.
  ///
  /// In es, this message translates to:
  /// **'Productos'**
  String get salesDetailLines;

  /// No description provided for @salesLineName.
  ///
  /// In es, this message translates to:
  /// **'{product} · {variant}'**
  String salesLineName(String product, String variant);

  /// No description provided for @salesLineQty.
  ///
  /// In es, this message translates to:
  /// **'{quantity} × {price}'**
  String salesLineQty(int quantity, String price);

  /// No description provided for @salesLineDiscount.
  ///
  /// In es, this message translates to:
  /// **'Descuento {amount}'**
  String salesLineDiscount(String amount);

  /// No description provided for @salesLineRefunded.
  ///
  /// In es, this message translates to:
  /// **'Devueltas: {quantity}'**
  String salesLineRefunded(int quantity);

  /// No description provided for @salesDetailDiscounts.
  ///
  /// In es, this message translates to:
  /// **'Descuentos'**
  String get salesDetailDiscounts;

  /// No description provided for @salesDiscountOrder.
  ///
  /// In es, this message translates to:
  /// **'A toda la venta'**
  String get salesDiscountOrder;

  /// No description provided for @salesDiscountLine.
  ///
  /// In es, this message translates to:
  /// **'Al renglón {lineNo}'**
  String salesDiscountLine(int lineNo);

  /// No description provided for @salesDiscountRow.
  ///
  /// In es, this message translates to:
  /// **'{scope}: {value} = {amount} · {reason}'**
  String salesDiscountRow(
    String scope,
    String value,
    String amount,
    String reason,
  );

  /// No description provided for @salesDiscountApproved.
  ///
  /// In es, this message translates to:
  /// **'Autorizó: {name}'**
  String salesDiscountApproved(String name);

  /// No description provided for @salesDetailTaxes.
  ///
  /// In es, this message translates to:
  /// **'Impuestos por tasa'**
  String get salesDetailTaxes;

  /// No description provided for @salesDetailPayment.
  ///
  /// In es, this message translates to:
  /// **'Pago'**
  String get salesDetailPayment;

  /// No description provided for @salesPaymentCash.
  ///
  /// In es, this message translates to:
  /// **'Efectivo {amount} · recibido {tendered} · cambio {change}'**
  String salesPaymentCash(String amount, String tendered, String change);

  /// No description provided for @salesDetailVoided.
  ///
  /// In es, this message translates to:
  /// **'Quitados del ticket antes de cobrar'**
  String get salesDetailVoided;

  /// No description provided for @salesVoidedRow.
  ///
  /// In es, this message translates to:
  /// **'{quantity} × {price} · {time} · {staff}'**
  String salesVoidedRow(int quantity, String price, String time, String staff);

  /// No description provided for @salesDetailRefunds.
  ///
  /// In es, this message translates to:
  /// **'Devoluciones y cancelaciones'**
  String get salesDetailRefunds;

  /// No description provided for @salesRefundKindRefund.
  ///
  /// In es, this message translates to:
  /// **'Devolución'**
  String get salesRefundKindRefund;

  /// No description provided for @salesRefundKindVoid.
  ///
  /// In es, this message translates to:
  /// **'Cancelación'**
  String get salesRefundKindVoid;

  /// No description provided for @salesRefundRow.
  ///
  /// In es, this message translates to:
  /// **'{kind} · {date} · {amount} · {reason}'**
  String salesRefundRow(String kind, String date, String amount, String reason);

  /// No description provided for @salesRefundLineRow.
  ///
  /// In es, this message translates to:
  /// **'Renglón {lineNo}: {quantity} pza · {amount}'**
  String salesRefundLineRow(int lineNo, int quantity, String amount);

  /// No description provided for @salesNone.
  ///
  /// In es, this message translates to:
  /// **'Ninguno'**
  String get salesNone;

  /// No description provided for @salesGross.
  ///
  /// In es, this message translates to:
  /// **'Subtotal'**
  String get salesGross;

  /// No description provided for @salesDiscountTotal.
  ///
  /// In es, this message translates to:
  /// **'Descuentos'**
  String get salesDiscountTotal;

  /// No description provided for @salesTotal.
  ///
  /// In es, this message translates to:
  /// **'Total'**
  String get salesTotal;

  /// No description provided for @salesRefundedTotal.
  ///
  /// In es, this message translates to:
  /// **'Devuelto'**
  String get salesRefundedTotal;

  /// No description provided for @deviceFolioPrefix.
  ///
  /// In es, this message translates to:
  /// **'Prefijo de folio'**
  String get deviceFolioPrefix;

  /// No description provided for @salesDateRange.
  ///
  /// In es, this message translates to:
  /// **'{from} – {to}'**
  String salesDateRange(String from, String to);

  /// No description provided for @cashLoadFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo leer el estado de la caja'**
  String get cashLoadFailed;

  /// No description provided for @cashOpenHint.
  ///
  /// In es, this message translates to:
  /// **'Cuenta el fondo de caja para abrir el turno'**
  String get cashOpenHint;

  /// No description provided for @cashOpen.
  ///
  /// In es, this message translates to:
  /// **'Abrir turno'**
  String get cashOpen;

  /// No description provided for @cashFloatDiffers.
  ///
  /// In es, this message translates to:
  /// **'El fondo no coincide con el último cierre ({amount})'**
  String cashFloatDiffers(String amount);

  /// No description provided for @cashShiftOpen.
  ///
  /// In es, this message translates to:
  /// **'Turno abierto el {date} por {name}'**
  String cashShiftOpen(String date, String name);

  /// No description provided for @cashFloatLine.
  ///
  /// In es, this message translates to:
  /// **'Fondo: {amount}'**
  String cashFloatLine(String amount);

  /// No description provided for @cashIn.
  ///
  /// In es, this message translates to:
  /// **'Entrada'**
  String get cashIn;

  /// No description provided for @cashOut.
  ///
  /// In es, this message translates to:
  /// **'Salida'**
  String get cashOut;

  /// No description provided for @cashOpenDrawer.
  ///
  /// In es, this message translates to:
  /// **'Abrir cajón'**
  String get cashOpenDrawer;

  /// No description provided for @cashClose.
  ///
  /// In es, this message translates to:
  /// **'Cerrar turno'**
  String get cashClose;

  /// No description provided for @cashBlindHint.
  ///
  /// In es, this message translates to:
  /// **'Cuenta el efectivo del cajón. El sistema muestra lo esperado después de confirmar.'**
  String get cashBlindHint;

  /// No description provided for @cashConfirmCount.
  ///
  /// In es, this message translates to:
  /// **'Confirmar conteo'**
  String get cashConfirmCount;

  /// No description provided for @cashConfirmTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Confirmar el conteo?'**
  String get cashConfirmTitle;

  /// No description provided for @cashConfirmBody.
  ///
  /// In es, this message translates to:
  /// **'Contaste {amount}. Después de confirmar, el conteo no se puede cambiar.'**
  String cashConfirmBody(String amount);

  /// No description provided for @cashExpected.
  ///
  /// In es, this message translates to:
  /// **'Esperado'**
  String get cashExpected;

  /// No description provided for @cashCounted.
  ///
  /// In es, this message translates to:
  /// **'Contado'**
  String get cashCounted;

  /// No description provided for @cashDifference.
  ///
  /// In es, this message translates to:
  /// **'Diferencia'**
  String get cashDifference;

  /// No description provided for @cashFloat.
  ///
  /// In es, this message translates to:
  /// **'Fondo de caja'**
  String get cashFloat;

  /// No description provided for @cashFlagged.
  ///
  /// In es, this message translates to:
  /// **'Esta diferencia queda marcada para el dueño y necesita una nota'**
  String get cashFlagged;

  /// No description provided for @cashSeeZ.
  ///
  /// In es, this message translates to:
  /// **'Ver corte Z'**
  String get cashSeeZ;

  /// No description provided for @cashNoteForDifference.
  ///
  /// In es, this message translates to:
  /// **'Nota sobre la diferencia'**
  String get cashNoteForDifference;

  /// No description provided for @cashFinishClose.
  ///
  /// In es, this message translates to:
  /// **'Terminar cierre'**
  String get cashFinishClose;

  /// No description provided for @cashPastShifts.
  ///
  /// In es, this message translates to:
  /// **'Cortes anteriores'**
  String get cashPastShifts;

  /// No description provided for @cashPastShift.
  ///
  /// In es, this message translates to:
  /// **'Corte Z {number}'**
  String cashPastShift(int number);

  /// No description provided for @cashCountTotal.
  ///
  /// In es, this message translates to:
  /// **'Total: {amount}'**
  String cashCountTotal(String amount);

  /// No description provided for @cashAmount.
  ///
  /// In es, this message translates to:
  /// **'Monto'**
  String get cashAmount;

  /// No description provided for @cashAmountInvalid.
  ///
  /// In es, this message translates to:
  /// **'Escribe un monto válido'**
  String get cashAmountInvalid;

  /// No description provided for @cashReasonRequired.
  ///
  /// In es, this message translates to:
  /// **'Elige un motivo'**
  String get cashReasonRequired;

  /// No description provided for @cashNoteRequired.
  ///
  /// In es, this message translates to:
  /// **'Escribe una nota'**
  String get cashNoteRequired;

  /// No description provided for @cashNote.
  ///
  /// In es, this message translates to:
  /// **'Nota'**
  String get cashNote;

  /// No description provided for @cashApprovalNeeded.
  ///
  /// In es, this message translates to:
  /// **'Sin la autorización de un gerente no se puede registrar'**
  String get cashApprovalNeeded;

  /// No description provided for @cashReasonChangeFund.
  ///
  /// In es, this message translates to:
  /// **'Fondo de cambio'**
  String get cashReasonChangeFund;

  /// No description provided for @cashReasonSupplier.
  ///
  /// In es, this message translates to:
  /// **'Pago a proveedor'**
  String get cashReasonSupplier;

  /// No description provided for @cashReasonBankDrop.
  ///
  /// In es, this message translates to:
  /// **'Depósito al banco'**
  String get cashReasonBankDrop;

  /// No description provided for @cashReasonOther.
  ///
  /// In es, this message translates to:
  /// **'Otro'**
  String get cashReasonOther;

  /// No description provided for @zTitle.
  ///
  /// In es, this message translates to:
  /// **'Corte Z {label}'**
  String zTitle(String label);

  /// No description provided for @zOpened.
  ///
  /// In es, this message translates to:
  /// **'Abrió: {date}, {name}'**
  String zOpened(String date, String name);

  /// No description provided for @zClosed.
  ///
  /// In es, this message translates to:
  /// **'Cerró: {date}, {name}'**
  String zClosed(String date, String name);

  /// No description provided for @zSaleCount.
  ///
  /// In es, this message translates to:
  /// **'Ventas'**
  String get zSaleCount;

  /// No description provided for @zGross.
  ///
  /// In es, this message translates to:
  /// **'Bruto'**
  String get zGross;

  /// No description provided for @zDiscounts.
  ///
  /// In es, this message translates to:
  /// **'Descuentos'**
  String get zDiscounts;

  /// No description provided for @zNet.
  ///
  /// In es, this message translates to:
  /// **'Neto'**
  String get zNet;

  /// No description provided for @zTaxes.
  ///
  /// In es, this message translates to:
  /// **'Impuestos, netos de devoluciones'**
  String get zTaxes;

  /// No description provided for @zRefunds.
  ///
  /// In es, this message translates to:
  /// **'Devoluciones ({count})'**
  String zRefunds(int count);

  /// No description provided for @zVoids.
  ///
  /// In es, this message translates to:
  /// **'Cancelaciones ({count})'**
  String zVoids(int count);

  /// No description provided for @zPrepaid.
  ///
  /// In es, this message translates to:
  /// **'Anticipos cobrados'**
  String get zPrepaid;

  /// No description provided for @zCashIn.
  ///
  /// In es, this message translates to:
  /// **'Entradas de efectivo'**
  String get zCashIn;

  /// No description provided for @zCashOut.
  ///
  /// In es, this message translates to:
  /// **'Salidas de efectivo'**
  String get zCashOut;

  /// No description provided for @zNote.
  ///
  /// In es, this message translates to:
  /// **'Nota: {note}'**
  String zNote(String note);

  /// No description provided for @printAction.
  ///
  /// In es, this message translates to:
  /// **'Imprimir'**
  String get printAction;

  /// No description provided for @printReprint.
  ///
  /// In es, this message translates to:
  /// **'Reimprimir'**
  String get printReprint;

  /// No description provided for @printFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo imprimir. Revisa la impresora.'**
  String get printFailed;

  /// No description provided for @printerTitle.
  ///
  /// In es, this message translates to:
  /// **'Impresora'**
  String get printerTitle;

  /// No description provided for @prStateOk.
  ///
  /// In es, this message translates to:
  /// **'Lista'**
  String get prStateOk;

  /// No description provided for @prStateFailed.
  ///
  /// In es, this message translates to:
  /// **'Revisar'**
  String get prStateFailed;

  /// No description provided for @prStateNone.
  ///
  /// In es, this message translates to:
  /// **'Sin impresora'**
  String get prStateNone;

  /// No description provided for @prLastOk.
  ///
  /// In es, this message translates to:
  /// **'Última impresión: {time}'**
  String prLastOk(String time);

  /// No description provided for @prNotTried.
  ///
  /// In es, this message translates to:
  /// **'Aún no se ha impreso nada en esta sesión.'**
  String get prNotTried;

  /// No description provided for @prFailedTitle.
  ///
  /// In es, this message translates to:
  /// **'No se pudo imprimir'**
  String get prFailedTitle;

  /// No description provided for @prReconnect.
  ///
  /// In es, this message translates to:
  /// **'Reconectar y probar'**
  String get prReconnect;

  /// No description provided for @prReconnecting.
  ///
  /// In es, this message translates to:
  /// **'Reconectando…'**
  String get prReconnecting;

  /// No description provided for @prReconnectPrint.
  ///
  /// In es, this message translates to:
  /// **'Reconectar e imprimir'**
  String get prReconnectPrint;

  /// No description provided for @prConfigure.
  ///
  /// In es, this message translates to:
  /// **'Configurar impresora'**
  String get prConfigure;

  /// No description provided for @prChange.
  ///
  /// In es, this message translates to:
  /// **'Cambiar'**
  String get prChange;

  /// No description provided for @prNoneBody.
  ///
  /// In es, this message translates to:
  /// **'Esta caja no tiene impresora. Los tickets no se imprimen.'**
  String get prNoneBody;

  /// No description provided for @prTestLine.
  ///
  /// In es, this message translates to:
  /// **'Prueba de conexión: {time}'**
  String prTestLine(String time);

  /// No description provided for @prTipOn.
  ///
  /// In es, this message translates to:
  /// **'¿Está prendida y con luz?'**
  String get prTipOn;

  /// No description provided for @prTipPaper.
  ///
  /// In es, this message translates to:
  /// **'¿Tiene papel y la tapa cerrada?'**
  String get prTipPaper;

  /// No description provided for @prTipBtOff.
  ///
  /// In es, this message translates to:
  /// **'El Bluetooth de la tableta está apagado: préndelo.'**
  String get prTipBtOff;

  /// No description provided for @prTipBtPermission.
  ///
  /// In es, this message translates to:
  /// **'La app no tiene permiso de Bluetooth: dáselo en Ajustes de Android.'**
  String get prTipBtPermission;

  /// No description provided for @prTipBtNear.
  ///
  /// In es, this message translates to:
  /// **'¿Está cerca de la tableta y vinculada en Bluetooth?'**
  String get prTipBtNear;

  /// No description provided for @prTipNetwork.
  ///
  /// In es, this message translates to:
  /// **'No encuentro la impresora en la red: ¿está conectada al mismo Wi-Fi o cable?'**
  String get prTipNetwork;

  /// No description provided for @printerHost.
  ///
  /// In es, this message translates to:
  /// **'Dirección IP'**
  String get printerHost;

  /// No description provided for @printerPort.
  ///
  /// In es, this message translates to:
  /// **'Puerto'**
  String get printerPort;

  /// No description provided for @printerTest.
  ///
  /// In es, this message translates to:
  /// **'Imprimir prueba'**
  String get printerTest;

  /// No description provided for @printerTestOk.
  ///
  /// In es, this message translates to:
  /// **'Prueba enviada'**
  String get printerTestOk;

  /// No description provided for @printerTestPage.
  ///
  /// In es, this message translates to:
  /// **'Prueba de impresora: Piña, café, jamón, ñ á é í ó ú \$12.50'**
  String get printerTestPage;

  /// No description provided for @saleNoShift.
  ///
  /// In es, this message translates to:
  /// **'Abre un turno para vender'**
  String get saleNoShift;

  /// No description provided for @saleOpenShift.
  ///
  /// In es, this message translates to:
  /// **'Ir a Caja'**
  String get saleOpenShift;

  /// No description provided for @navShifts.
  ///
  /// In es, this message translates to:
  /// **'Turnos'**
  String get navShifts;

  /// No description provided for @shiftsFlaggedOnly.
  ///
  /// In es, this message translates to:
  /// **'Solo diferencias'**
  String get shiftsFlaggedOnly;

  /// No description provided for @shiftsEmpty.
  ///
  /// In es, this message translates to:
  /// **'No hay turnos con estos filtros'**
  String get shiftsEmpty;

  /// No description provided for @shiftsForbidden.
  ///
  /// In es, this message translates to:
  /// **'No tienes permiso para ver los turnos de esta sucursal'**
  String get shiftsForbidden;

  /// No description provided for @shiftsColZ.
  ///
  /// In es, this message translates to:
  /// **'Corte'**
  String get shiftsColZ;

  /// No description provided for @shiftsColOpened.
  ///
  /// In es, this message translates to:
  /// **'Abierto'**
  String get shiftsColOpened;

  /// No description provided for @shiftsColCashier.
  ///
  /// In es, this message translates to:
  /// **'Abrió'**
  String get shiftsColCashier;

  /// No description provided for @shiftsOpenStatus.
  ///
  /// In es, this message translates to:
  /// **'Abierto'**
  String get shiftsOpenStatus;

  /// No description provided for @shiftsFlagged.
  ///
  /// In es, this message translates to:
  /// **'Diferencia marcada'**
  String get shiftsFlagged;

  /// No description provided for @shiftsMovements.
  ///
  /// In es, this message translates to:
  /// **'Movimientos de efectivo'**
  String get shiftsMovements;

  /// No description provided for @shiftsNotes.
  ///
  /// In es, this message translates to:
  /// **'Notas'**
  String get shiftsNotes;

  /// No description provided for @shiftsAddNote.
  ///
  /// In es, this message translates to:
  /// **'Agregar nota'**
  String get shiftsAddNote;

  /// No description provided for @shiftsNoteHint.
  ///
  /// In es, this message translates to:
  /// **'Corrección o comentario. El conteo no cambia.'**
  String get shiftsNoteHint;

  /// No description provided for @shiftsLoadMore.
  ///
  /// In es, this message translates to:
  /// **'Cargar más'**
  String get shiftsLoadMore;

  /// No description provided for @shiftsAllDates.
  ///
  /// In es, this message translates to:
  /// **'Todas las fechas'**
  String get shiftsAllDates;

  /// No description provided for @auditSaleDiscountOverLimit.
  ///
  /// In es, this message translates to:
  /// **'Descuento sobre el límite'**
  String get auditSaleDiscountOverLimit;

  /// No description provided for @auditSaleRefunded.
  ///
  /// In es, this message translates to:
  /// **'Devolución'**
  String get auditSaleRefunded;

  /// No description provided for @auditSaleVoided.
  ///
  /// In es, this message translates to:
  /// **'Venta cancelada'**
  String get auditSaleVoided;

  /// No description provided for @auditSaleTicketDiscarded.
  ///
  /// In es, this message translates to:
  /// **'Ticket descartado'**
  String get auditSaleTicketDiscarded;

  /// No description provided for @auditCashShiftOpened.
  ///
  /// In es, this message translates to:
  /// **'Turno abierto'**
  String get auditCashShiftOpened;

  /// No description provided for @auditCashMovement.
  ///
  /// In es, this message translates to:
  /// **'Movimiento de efectivo'**
  String get auditCashMovement;

  /// No description provided for @auditCashShiftClosed.
  ///
  /// In es, this message translates to:
  /// **'Turno cerrado'**
  String get auditCashShiftClosed;

  /// No description provided for @auditCashVarianceFlagged.
  ///
  /// In es, this message translates to:
  /// **'Diferencia de caja marcada'**
  String get auditCashVarianceFlagged;

  /// No description provided for @auditCashDrawerOpened.
  ///
  /// In es, this message translates to:
  /// **'Cajón abierto sin venta'**
  String get auditCashDrawerOpened;

  /// No description provided for @auditCashNoteAdded.
  ///
  /// In es, this message translates to:
  /// **'Nota en turno'**
  String get auditCashNoteAdded;

  /// No description provided for @stockInventory.
  ///
  /// In es, this message translates to:
  /// **'Inventario'**
  String get stockInventory;

  /// No description provided for @stockHowMany.
  ///
  /// In es, this message translates to:
  /// **'¿Cuánto salió de {name}?'**
  String stockHowMany(String name);

  /// No description provided for @stockTrays.
  ///
  /// In es, this message translates to:
  /// **'{count} charolas'**
  String stockTrays(int count);

  /// No description provided for @stockProduced.
  ///
  /// In es, this message translates to:
  /// **'{count} de {name} registrados'**
  String stockProduced(String name, int count);

  /// No description provided for @stockOnHand.
  ///
  /// In es, this message translates to:
  /// **'En existencia: {count}'**
  String stockOnHand(int count);

  /// No description provided for @stockRecordWaste.
  ///
  /// In es, this message translates to:
  /// **'Registrar merma'**
  String get stockRecordWaste;

  /// No description provided for @stockCount.
  ///
  /// In es, this message translates to:
  /// **'Contar inventario'**
  String get stockCount;

  /// No description provided for @stockCountHint.
  ///
  /// In es, this message translates to:
  /// **'Escribe las piezas que hay. Lo que dejes vacío no se cuenta.'**
  String get stockCountHint;

  /// No description provided for @stockWasteList.
  ///
  /// In es, this message translates to:
  /// **'Para merma hoy'**
  String get stockWasteList;

  /// No description provided for @stockLotLine.
  ///
  /// In es, this message translates to:
  /// **'{count} piezas, hechas el {date}'**
  String stockLotLine(String date, int count);

  /// No description provided for @stockConfirmWaste.
  ///
  /// In es, this message translates to:
  /// **'Confirmar'**
  String get stockConfirmWaste;

  /// No description provided for @stockByAge.
  ///
  /// In es, this message translates to:
  /// **'Existencias'**
  String get stockByAge;

  /// No description provided for @stockAges.
  ///
  /// In es, this message translates to:
  /// **'Frescos: {fresh} · Día anterior: {dayOld}'**
  String stockAges(int fresh, int dayOld);

  /// No description provided for @stockWasteIncomplete.
  ///
  /// In es, this message translates to:
  /// **'Elige producto, piezas y motivo'**
  String get stockWasteIncomplete;

  /// No description provided for @stockProduct.
  ///
  /// In es, this message translates to:
  /// **'Producto'**
  String get stockProduct;

  /// No description provided for @stockUnits.
  ///
  /// In es, this message translates to:
  /// **'Piezas'**
  String get stockUnits;

  /// No description provided for @wasteReasonBurnt.
  ///
  /// In es, this message translates to:
  /// **'Quemado'**
  String get wasteReasonBurnt;

  /// No description provided for @wasteReasonExpired.
  ///
  /// In es, this message translates to:
  /// **'Caducado'**
  String get wasteReasonExpired;

  /// No description provided for @wasteReasonDamaged.
  ///
  /// In es, this message translates to:
  /// **'Dañado'**
  String get wasteReasonDamaged;

  /// No description provided for @wasteReasonUnsold.
  ///
  /// In es, this message translates to:
  /// **'Sin vender'**
  String get wasteReasonUnsold;

  /// No description provided for @saleDayOldOption.
  ///
  /// In es, this message translates to:
  /// **'{name} día anterior ({count})'**
  String saleDayOldOption(String name, int count);

  /// No description provided for @saleDayOldTag.
  ///
  /// In es, this message translates to:
  /// **' (día anterior)'**
  String get saleDayOldTag;

  /// No description provided for @saleStockLow.
  ///
  /// In es, this message translates to:
  /// **'Quedan pocas piezas de {name} según el sistema'**
  String saleStockLow(String name);

  /// No description provided for @stockTransfers.
  ///
  /// In es, this message translates to:
  /// **'Transferencias'**
  String get stockTransfers;

  /// No description provided for @stockWaste.
  ///
  /// In es, this message translates to:
  /// **'Merma'**
  String get stockWaste;

  /// No description provided for @stockEventProduction.
  ///
  /// In es, this message translates to:
  /// **'Producción'**
  String get stockEventProduction;

  /// No description provided for @stockEventSale.
  ///
  /// In es, this message translates to:
  /// **'Venta'**
  String get stockEventSale;

  /// No description provided for @stockEventRefund.
  ///
  /// In es, this message translates to:
  /// **'Devolución'**
  String get stockEventRefund;

  /// No description provided for @stockEventWaste.
  ///
  /// In es, this message translates to:
  /// **'Merma'**
  String get stockEventWaste;

  /// No description provided for @stockEventTransferOut.
  ///
  /// In es, this message translates to:
  /// **'Enviado a otra sucursal'**
  String get stockEventTransferOut;

  /// No description provided for @stockEventTransferIn.
  ///
  /// In es, this message translates to:
  /// **'Recibido de otra sucursal'**
  String get stockEventTransferIn;

  /// No description provided for @stockEventCount.
  ///
  /// In es, this message translates to:
  /// **'Ajuste por conteo'**
  String get stockEventCount;

  /// No description provided for @stockCheckOk.
  ///
  /// In es, this message translates to:
  /// **'Revisión nocturna correcta: {date}'**
  String stockCheckOk(String date);

  /// No description provided for @stockCheckBad.
  ///
  /// In es, this message translates to:
  /// **'La revisión nocturna encontró {count} diferencias'**
  String stockCheckBad(int count);

  /// No description provided for @stockEmpty.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay movimientos de inventario'**
  String get stockEmpty;

  /// No description provided for @stockFresh.
  ///
  /// In es, this message translates to:
  /// **'Frescos'**
  String get stockFresh;

  /// No description provided for @stockDayOld.
  ///
  /// In es, this message translates to:
  /// **'Día anterior'**
  String get stockDayOld;

  /// No description provided for @stockWasteDue.
  ///
  /// In es, this message translates to:
  /// **'Para merma'**
  String get stockWasteDue;

  /// No description provided for @stockTotal.
  ///
  /// In es, this message translates to:
  /// **'Total'**
  String get stockTotal;

  /// No description provided for @stockSendTransfer.
  ///
  /// In es, this message translates to:
  /// **'Enviar a otra sucursal'**
  String get stockSendTransfer;

  /// No description provided for @stockNoTransfers.
  ///
  /// In es, this message translates to:
  /// **'No hay transferencias'**
  String get stockNoTransfers;

  /// No description provided for @stockTransferFlagged.
  ///
  /// In es, this message translates to:
  /// **'Lo recibido no coincide con lo enviado'**
  String get stockTransferFlagged;

  /// No description provided for @stockTransferLine.
  ///
  /// In es, this message translates to:
  /// **'De {from} a {to}'**
  String stockTransferLine(String from, String to);

  /// No description provided for @stockTransferUnits.
  ///
  /// In es, this message translates to:
  /// **'{name}: enviadas {sent}, recibidas {received}'**
  String stockTransferUnits(String name, String received, int sent);

  /// No description provided for @stockReceive.
  ///
  /// In es, this message translates to:
  /// **'Recibir'**
  String get stockReceive;

  /// No description provided for @stockReceiveHint.
  ///
  /// In es, this message translates to:
  /// **'Escribe lo que llegó. Si no coincide, queda marcado.'**
  String get stockReceiveHint;

  /// No description provided for @stockReceiveField.
  ///
  /// In es, this message translates to:
  /// **'{name} (enviadas {sent})'**
  String stockReceiveField(String name, int sent);

  /// No description provided for @stockTransferIncomplete.
  ///
  /// In es, this message translates to:
  /// **'Elige dos sucursales y al menos un producto'**
  String get stockTransferIncomplete;

  /// No description provided for @stockNotEnough.
  ///
  /// In es, this message translates to:
  /// **'No hay suficiente existencia para enviar'**
  String get stockNotEnough;

  /// No description provided for @stockFromBranch.
  ///
  /// In es, this message translates to:
  /// **'Sucursal que envía'**
  String get stockFromBranch;

  /// No description provided for @stockToBranch.
  ///
  /// In es, this message translates to:
  /// **'Sucursal que recibe'**
  String get stockToBranch;

  /// No description provided for @stockTransferField.
  ///
  /// In es, this message translates to:
  /// **'{name} (hay {count})'**
  String stockTransferField(String name, int count);

  /// No description provided for @stockWasteTotal.
  ///
  /// In es, this message translates to:
  /// **'Costo de la merma: {amount}'**
  String stockWasteTotal(String amount);

  /// No description provided for @stockNoWaste.
  ///
  /// In es, this message translates to:
  /// **'No hay merma registrada'**
  String get stockNoWaste;

  /// No description provided for @stockWasteLine.
  ///
  /// In es, this message translates to:
  /// **'{count} piezas · {reason} · {date}'**
  String stockWasteLine(String reason, String date, int count);

  /// No description provided for @catalogVariantCost.
  ///
  /// In es, this message translates to:
  /// **'Costo (opcional)'**
  String get catalogVariantCost;

  /// No description provided for @catalogVariantTray.
  ///
  /// In es, this message translates to:
  /// **'Piezas por charola (opcional)'**
  String get catalogVariantTray;

  /// No description provided for @navDayOld.
  ///
  /// In es, this message translates to:
  /// **'Pan del día anterior'**
  String get navDayOld;

  /// No description provided for @dayOldTitle.
  ///
  /// In es, this message translates to:
  /// **'Reglas del día anterior'**
  String get dayOldTitle;

  /// No description provided for @dayOldIntro.
  ///
  /// In es, this message translates to:
  /// **'Cada producto puede bajar de precio después de unos días y pasar a merma después. Elige productos, o una categoría completa, y aplica la regla.'**
  String get dayOldIntro;

  /// No description provided for @dayOldNoRule.
  ///
  /// In es, this message translates to:
  /// **'Sin regla'**
  String get dayOldNoRule;

  /// No description provided for @dayOldRuleText.
  ///
  /// In es, this message translates to:
  /// **'Al día {after}: {percent} menos'**
  String dayOldRuleText(String percent, int after);

  /// No description provided for @dayOldRuleWithWaste.
  ///
  /// In es, this message translates to:
  /// **'Al día {after}: {percent} menos · día {waste}: merma'**
  String dayOldRuleWithWaste(String percent, int after, int waste);

  /// No description provided for @dayOldWasteOnly.
  ///
  /// In es, this message translates to:
  /// **'Día {waste}: merma'**
  String dayOldWasteOnly(int waste);

  /// No description provided for @dayOldSelected.
  ///
  /// In es, this message translates to:
  /// **'{count} seleccionados'**
  String dayOldSelected(int count);

  /// No description provided for @dayOldSelectCategory.
  ///
  /// In es, this message translates to:
  /// **'Toda la categoría'**
  String get dayOldSelectCategory;

  /// No description provided for @dayOldApply.
  ///
  /// In es, this message translates to:
  /// **'Aplicar regla'**
  String get dayOldApply;

  /// No description provided for @dayOldEditTitle.
  ///
  /// In es, this message translates to:
  /// **'Regla para {count} productos'**
  String dayOldEditTitle(int count);

  /// No description provided for @dayOldAfterDays.
  ///
  /// In es, this message translates to:
  /// **'Días para bajar de precio'**
  String get dayOldAfterDays;

  /// No description provided for @dayOldPercent.
  ///
  /// In es, this message translates to:
  /// **'Descuento (%)'**
  String get dayOldPercent;

  /// No description provided for @dayOldWasteDays.
  ///
  /// In es, this message translates to:
  /// **'Días para mandar a merma (opcional)'**
  String get dayOldWasteDays;

  /// No description provided for @dayOldRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar regla'**
  String get dayOldRemove;

  /// No description provided for @dayOldInvalid.
  ///
  /// In es, this message translates to:
  /// **'Los días y el descuento van juntos, y la merma va después del descuento'**
  String get dayOldInvalid;

  /// No description provided for @dayOldSaved.
  ///
  /// In es, this message translates to:
  /// **'Regla guardada. Las cajas la reciben al sincronizar.'**
  String get dayOldSaved;

  /// No description provided for @dayOldEmpty.
  ///
  /// In es, this message translates to:
  /// **'No hay productos todavía'**
  String get dayOldEmpty;

  /// No description provided for @stockCosts.
  ///
  /// In es, this message translates to:
  /// **'Costos'**
  String get stockCosts;

  /// No description provided for @stockCostHint.
  ///
  /// In es, this message translates to:
  /// **'El costo por pieza aparece en la merma. Déjalo vacío si aún no lo sabes.'**
  String get stockCostHint;

  /// No description provided for @stockCostLabel.
  ///
  /// In es, this message translates to:
  /// **'Costo de {name}'**
  String stockCostLabel(String name);

  /// No description provided for @stockCostPrice.
  ///
  /// In es, this message translates to:
  /// **'Precio {price}'**
  String stockCostPrice(String price);

  /// No description provided for @stockCostSaved.
  ///
  /// In es, this message translates to:
  /// **'Costo guardado'**
  String get stockCostSaved;

  /// No description provided for @receiptPaidFromBalance.
  ///
  /// In es, this message translates to:
  /// **'Pagado con saldo del pedido'**
  String get receiptPaidFromBalance;

  /// No description provided for @receiptBalance.
  ///
  /// In es, this message translates to:
  /// **'Saldo'**
  String get receiptBalance;

  /// No description provided for @claimTitle.
  ///
  /// In es, this message translates to:
  /// **'Comprobante de anticipo'**
  String get claimTitle;

  /// No description provided for @claimPaid.
  ///
  /// In es, this message translates to:
  /// **'Anticipo'**
  String get claimPaid;

  /// No description provided for @ordersToday.
  ///
  /// In es, this message translates to:
  /// **'Pedidos de hoy'**
  String get ordersToday;

  /// No description provided for @ordersEmpty.
  ///
  /// In es, this message translates to:
  /// **'No hay pedidos para hoy'**
  String get ordersEmpty;

  /// No description provided for @ordersHandOver.
  ///
  /// In es, this message translates to:
  /// **'Entregar'**
  String get ordersHandOver;

  /// No description provided for @ordersHandedOver.
  ///
  /// In es, this message translates to:
  /// **'Entregado'**
  String get ordersHandedOver;

  /// No description provided for @ordersPrepay.
  ///
  /// In es, this message translates to:
  /// **'Abonar'**
  String get ordersPrepay;

  /// No description provided for @ordersPrepayOther.
  ///
  /// In es, this message translates to:
  /// **'Abonar a un cliente'**
  String get ordersPrepayOther;

  /// No description provided for @ordersTakeOrder.
  ///
  /// In es, this message translates to:
  /// **'Tomar pedido'**
  String get ordersTakeOrder;

  /// No description provided for @ordersLowBalance.
  ///
  /// In es, this message translates to:
  /// **'Saldo bajo'**
  String get ordersLowBalance;

  /// No description provided for @ordersBalance.
  ///
  /// In es, this message translates to:
  /// **'Saldo {amount}'**
  String ordersBalance(String amount);

  /// No description provided for @ordersLine.
  ///
  /// In es, this message translates to:
  /// **'{count} × {name}'**
  String ordersLine(String name, int count);

  /// No description provided for @ordersPrepayTitle.
  ///
  /// In es, this message translates to:
  /// **'Anticipo de {name}'**
  String ordersPrepayTitle(String name);

  /// No description provided for @ordersAmount.
  ///
  /// In es, this message translates to:
  /// **'Monto'**
  String get ordersAmount;

  /// No description provided for @ordersPrepaid.
  ///
  /// In es, this message translates to:
  /// **'Anticipo de {amount} registrado'**
  String ordersPrepaid(String amount);

  /// No description provided for @ordersSearchCustomer.
  ///
  /// In es, this message translates to:
  /// **'Buscar cliente por nombre o teléfono'**
  String get ordersSearchCustomer;

  /// No description provided for @ordersNeedsServer.
  ///
  /// In es, this message translates to:
  /// **'Se necesita conexión con el servidor para buscar clientes'**
  String get ordersNeedsServer;

  /// No description provided for @ordersNoShift.
  ///
  /// In es, this message translates to:
  /// **'Abre un turno para entregar pedidos o recibir anticipos'**
  String get ordersNoShift;

  /// No description provided for @ordersForToday.
  ///
  /// In es, this message translates to:
  /// **'Para pedidos de hoy'**
  String get ordersForToday;

  /// No description provided for @ordersPickupFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo registrar la entrega'**
  String get ordersPickupFailed;

  /// No description provided for @ordersWeekdayLetters.
  ///
  /// In es, this message translates to:
  /// **'L,M,M,J,V,S,D'**
  String get ordersWeekdayLetters;

  /// No description provided for @ordersOneOffOn.
  ///
  /// In es, this message translates to:
  /// **'Para el {date} a las {time}'**
  String ordersOneOffOn(String date, String time);

  /// No description provided for @ordersStandingOn.
  ///
  /// In es, this message translates to:
  /// **'{days} a las {time}'**
  String ordersStandingOn(String days, String time);

  /// No description provided for @ordersActive.
  ///
  /// In es, this message translates to:
  /// **'Activo'**
  String get ordersActive;

  /// No description provided for @ordersPaused.
  ///
  /// In es, this message translates to:
  /// **'En pausa'**
  String get ordersPaused;

  /// No description provided for @ordersEnded.
  ///
  /// In es, this message translates to:
  /// **'Terminado'**
  String get ordersEnded;

  /// No description provided for @ordersEntryPayment.
  ///
  /// In es, this message translates to:
  /// **'Anticipo'**
  String get ordersEntryPayment;

  /// No description provided for @ordersEntryPickup.
  ///
  /// In es, this message translates to:
  /// **'Entrega'**
  String get ordersEntryPickup;

  /// No description provided for @ordersEntryMissed.
  ///
  /// In es, this message translates to:
  /// **'No recogido'**
  String get ordersEntryMissed;

  /// No description provided for @ordersEntryAdjustment.
  ///
  /// In es, this message translates to:
  /// **'Devolución al saldo'**
  String get ordersEntryAdjustment;

  /// No description provided for @ordersNewCustomer.
  ///
  /// In es, this message translates to:
  /// **'Nuevo cliente'**
  String get ordersNewCustomer;

  /// No description provided for @ordersNoCustomers.
  ///
  /// In es, this message translates to:
  /// **'No hay clientes con esa búsqueda'**
  String get ordersNoCustomers;

  /// No description provided for @ordersNameRequired.
  ///
  /// In es, this message translates to:
  /// **'Escribe el nombre del cliente'**
  String get ordersNameRequired;

  /// No description provided for @ordersPhoneInUse.
  ///
  /// In es, this message translates to:
  /// **'Ese teléfono ya es de otro cliente'**
  String get ordersPhoneInUse;

  /// No description provided for @ordersCustomerName.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get ordersCustomerName;

  /// No description provided for @ordersCustomerPhone.
  ///
  /// In es, this message translates to:
  /// **'Teléfono (opcional)'**
  String get ordersCustomerPhone;

  /// No description provided for @ordersSkipDay.
  ///
  /// In es, this message translates to:
  /// **'Saltar un día'**
  String get ordersSkipDay;

  /// No description provided for @ordersResume.
  ///
  /// In es, this message translates to:
  /// **'Reanudar'**
  String get ordersResume;

  /// No description provided for @ordersPause.
  ///
  /// In es, this message translates to:
  /// **'Pausar'**
  String get ordersPause;

  /// No description provided for @ordersEnd.
  ///
  /// In es, this message translates to:
  /// **'Terminar'**
  String get ordersEnd;

  /// No description provided for @ordersOrders.
  ///
  /// In es, this message translates to:
  /// **'Pedidos'**
  String get ordersOrders;

  /// No description provided for @ordersNewOrder.
  ///
  /// In es, this message translates to:
  /// **'Nuevo pedido'**
  String get ordersNewOrder;

  /// No description provided for @ordersHistory.
  ///
  /// In es, this message translates to:
  /// **'Movimientos del saldo'**
  String get ordersHistory;

  /// No description provided for @ordersFormIncomplete.
  ///
  /// In es, this message translates to:
  /// **'Elige días, hora y al menos un producto'**
  String get ordersFormIncomplete;

  /// No description provided for @ordersStanding.
  ///
  /// In es, this message translates to:
  /// **'Todas las semanas'**
  String get ordersStanding;

  /// No description provided for @ordersOneOff.
  ///
  /// In es, this message translates to:
  /// **'Una sola vez'**
  String get ordersOneOff;

  /// No description provided for @ordersStartsOn.
  ///
  /// In es, this message translates to:
  /// **'Empieza el {date}'**
  String ordersStartsOn(String date);

  /// No description provided for @ordersDate.
  ///
  /// In es, this message translates to:
  /// **'Fecha: {date}'**
  String ordersDate(String date);

  /// No description provided for @ordersPickupTime.
  ///
  /// In es, this message translates to:
  /// **'Hora de entrega (HH:MM)'**
  String get ordersPickupTime;

  /// No description provided for @ordersChargeMissed.
  ///
  /// In es, this message translates to:
  /// **'Cobrar si no lo recogen'**
  String get ordersChargeMissed;

  /// No description provided for @ordersProducts.
  ///
  /// In es, this message translates to:
  /// **'Productos'**
  String get ordersProducts;

  /// No description provided for @ordersQuantityOf.
  ///
  /// In es, this message translates to:
  /// **'{name} ({price})'**
  String ordersQuantityOf(String name, String price);

  /// No description provided for @ordersScheduleStatus.
  ///
  /// In es, this message translates to:
  /// **'{schedule} · {status}'**
  String ordersScheduleStatus(String schedule, String status);

  /// No description provided for @reportsDashboard.
  ///
  /// In es, this message translates to:
  /// **'Resumen'**
  String get reportsDashboard;

  /// No description provided for @reportsSales.
  ///
  /// In es, this message translates to:
  /// **'Ventas'**
  String get reportsSales;

  /// No description provided for @reportsStock.
  ///
  /// In es, this message translates to:
  /// **'Inventario'**
  String get reportsStock;

  /// No description provided for @reportsBalances.
  ///
  /// In es, this message translates to:
  /// **'Saldos de clientes'**
  String get reportsBalances;

  /// No description provided for @reportsRange.
  ///
  /// In es, this message translates to:
  /// **'{from} a {to}'**
  String reportsRange(String from, String to);

  /// No description provided for @reportsExported.
  ///
  /// In es, this message translates to:
  /// **'Archivo listo: {name}'**
  String reportsExported(String name);

  /// No description provided for @reportsNoCompare.
  ///
  /// In es, this message translates to:
  /// **'Sin datos de la semana pasada'**
  String get reportsNoCompare;

  /// No description provided for @reportsVsLastWeek.
  ///
  /// In es, this message translates to:
  /// **'{change} contra el mismo día de la semana pasada'**
  String reportsVsLastWeek(String change);

  /// No description provided for @reportsDayOf.
  ///
  /// In es, this message translates to:
  /// **'Día {date}'**
  String reportsDayOf(String date);

  /// No description provided for @reportsNetSales.
  ///
  /// In es, this message translates to:
  /// **'Venta neta'**
  String get reportsNetSales;

  /// No description provided for @reportsTickets.
  ///
  /// In es, this message translates to:
  /// **'Tickets'**
  String get reportsTickets;

  /// No description provided for @reportsAverageTicket.
  ///
  /// In es, this message translates to:
  /// **'Ticket promedio'**
  String get reportsAverageTicket;

  /// No description provided for @reportsRefunds.
  ///
  /// In es, this message translates to:
  /// **'Devoluciones'**
  String get reportsRefunds;

  /// No description provided for @reportsWaste.
  ///
  /// In es, this message translates to:
  /// **'Merma'**
  String get reportsWaste;

  /// No description provided for @reportsUnits.
  ///
  /// In es, this message translates to:
  /// **'{count} piezas'**
  String reportsUnits(int count);

  /// No description provided for @reportsPrepaid.
  ///
  /// In es, this message translates to:
  /// **'Anticipos cobrados'**
  String get reportsPrepaid;

  /// No description provided for @reportsFlaggedShifts.
  ///
  /// In es, this message translates to:
  /// **'Cortes con diferencia'**
  String get reportsFlaggedShifts;

  /// No description provided for @reportsCustomersOwing.
  ///
  /// In es, this message translates to:
  /// **'Clientes con saldo en contra'**
  String get reportsCustomersOwing;

  /// No description provided for @reportsByHour.
  ///
  /// In es, this message translates to:
  /// **'Venta por hora'**
  String get reportsByHour;

  /// No description provided for @reportsLast14Days.
  ///
  /// In es, this message translates to:
  /// **'Últimos 14 días'**
  String get reportsLast14Days;

  /// No description provided for @reportsTopProducts.
  ///
  /// In es, this message translates to:
  /// **'Más vendidos'**
  String get reportsTopProducts;

  /// No description provided for @reportsByBranch.
  ///
  /// In es, this message translates to:
  /// **'Por sucursal'**
  String get reportsByBranch;

  /// No description provided for @reportsTicketsCount.
  ///
  /// In es, this message translates to:
  /// **'{count} tickets'**
  String reportsTicketsCount(int count);

  /// No description provided for @reportsExportExcel.
  ///
  /// In es, this message translates to:
  /// **'Excel'**
  String get reportsExportExcel;

  /// No description provided for @reportsExportPdf.
  ///
  /// In es, this message translates to:
  /// **'PDF'**
  String get reportsExportPdf;

  /// No description provided for @reportsExportCsv.
  ///
  /// In es, this message translates to:
  /// **'CSV'**
  String get reportsExportCsv;

  /// No description provided for @reportsByDay.
  ///
  /// In es, this message translates to:
  /// **'Día'**
  String get reportsByDay;

  /// No description provided for @reportsHour.
  ///
  /// In es, this message translates to:
  /// **'Hora'**
  String get reportsHour;

  /// No description provided for @reportsTill.
  ///
  /// In es, this message translates to:
  /// **'Caja'**
  String get reportsTill;

  /// No description provided for @reportsCashier.
  ///
  /// In es, this message translates to:
  /// **'Cajero'**
  String get reportsCashier;

  /// No description provided for @reportsProduct.
  ///
  /// In es, this message translates to:
  /// **'Producto'**
  String get reportsProduct;

  /// No description provided for @reportsTaxRate.
  ///
  /// In es, this message translates to:
  /// **'Impuesto'**
  String get reportsTaxRate;

  /// No description provided for @reportsGroupBy.
  ///
  /// In es, this message translates to:
  /// **'Agrupar por'**
  String get reportsGroupBy;

  /// No description provided for @reportsBase.
  ///
  /// In es, this message translates to:
  /// **'Base'**
  String get reportsBase;

  /// No description provided for @reportsTax.
  ///
  /// In es, this message translates to:
  /// **'Impuesto'**
  String get reportsTax;

  /// No description provided for @reportsNet.
  ///
  /// In es, this message translates to:
  /// **'Vendido'**
  String get reportsNet;

  /// No description provided for @reportsTotal.
  ///
  /// In es, this message translates to:
  /// **'Total'**
  String get reportsTotal;

  /// No description provided for @reportsProduced.
  ///
  /// In es, this message translates to:
  /// **'Producido'**
  String get reportsProduced;

  /// No description provided for @reportsSold.
  ///
  /// In es, this message translates to:
  /// **'Vendido'**
  String get reportsSold;

  /// No description provided for @reportsWasteCost.
  ///
  /// In es, this message translates to:
  /// **'Costo de merma'**
  String get reportsWasteCost;

  /// No description provided for @reportsOnHand.
  ///
  /// In es, this message translates to:
  /// **'Existencia al cierre'**
  String get reportsOnHand;

  /// No description provided for @ovenOff.
  ///
  /// In es, this message translates to:
  /// **'El servicio de horno está apagado en esta sucursal'**
  String get ovenOff;

  /// No description provided for @ovenCounter.
  ///
  /// In es, this message translates to:
  /// **'Mostrador'**
  String get ovenCounter;

  /// No description provided for @ovenBoard.
  ///
  /// In es, this message translates to:
  /// **'Horno'**
  String get ovenBoard;

  /// No description provided for @ovenNewDish.
  ///
  /// In es, this message translates to:
  /// **'Recibir platillo'**
  String get ovenNewDish;

  /// No description provided for @ovenReadyToCall.
  ///
  /// In es, this message translates to:
  /// **'Listos para avisar al cliente'**
  String get ovenReadyToCall;

  /// No description provided for @ovenNoneReady.
  ///
  /// In es, this message translates to:
  /// **'Ningún platillo listo todavía'**
  String get ovenNoneReady;

  /// No description provided for @ovenWaiting.
  ///
  /// In es, this message translates to:
  /// **'En espera o en el horno'**
  String get ovenWaiting;

  /// No description provided for @ovenHandOver.
  ///
  /// In es, this message translates to:
  /// **'Entregar'**
  String get ovenHandOver;

  /// No description provided for @ovenChargeAndHandOver.
  ///
  /// In es, this message translates to:
  /// **'Cobrar {amount} y entregar'**
  String ovenChargeAndHandOver(String amount);

  /// No description provided for @ovenPickedUp.
  ///
  /// In es, this message translates to:
  /// **'Entregado: ficha {tag}, {name}'**
  String ovenPickedUp(String tag, String name);

  /// No description provided for @ovenInOven.
  ///
  /// In es, this message translates to:
  /// **'En el horno'**
  String get ovenInOven;

  /// No description provided for @ovenReceived.
  ///
  /// In es, this message translates to:
  /// **'Recibido'**
  String get ovenReceived;

  /// No description provided for @ovenTagLabel.
  ///
  /// In es, this message translates to:
  /// **'Número de ficha'**
  String get ovenTagLabel;

  /// No description provided for @ovenDescription.
  ///
  /// In es, this message translates to:
  /// **'Platillo y recipiente'**
  String get ovenDescription;

  /// No description provided for @ovenWeightKg.
  ///
  /// In es, this message translates to:
  /// **'Peso (kg)'**
  String get ovenWeightKg;

  /// No description provided for @ovenRequestedAt.
  ///
  /// In es, this message translates to:
  /// **'Lo quiere a las {time}'**
  String ovenRequestedAt(String time);

  /// No description provided for @ovenFeeLine.
  ///
  /// In es, this message translates to:
  /// **'{base} + {perKg}/kg = {fee}'**
  String ovenFeeLine(String base, String perKg, String fee);

  /// No description provided for @ovenPayNow.
  ///
  /// In es, this message translates to:
  /// **'Cobrar ahora'**
  String get ovenPayNow;

  /// No description provided for @ovenIncomplete.
  ///
  /// In es, this message translates to:
  /// **'Escribe nombre, elige el platillo y escribe el peso (hasta 100 kg)'**
  String get ovenIncomplete;

  /// No description provided for @ovenSave.
  ///
  /// In es, this message translates to:
  /// **'Recibir'**
  String get ovenSave;

  /// No description provided for @ovenQueueEmpty.
  ///
  /// In es, this message translates to:
  /// **'No hay platillos en espera'**
  String get ovenQueueEmpty;

  /// No description provided for @ovenToOven.
  ///
  /// In es, this message translates to:
  /// **'Al horno'**
  String get ovenToOven;

  /// No description provided for @ovenMarkReady.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get ovenMarkReady;

  /// No description provided for @ovenClaimTitle.
  ///
  /// In es, this message translates to:
  /// **'Servicio de horno'**
  String get ovenClaimTitle;

  /// No description provided for @ovenTag.
  ///
  /// In es, this message translates to:
  /// **'Ficha {tag}'**
  String ovenTag(String tag);

  /// No description provided for @ovenDishWeight.
  ///
  /// In es, this message translates to:
  /// **'{name}, {kg} kg'**
  String ovenDishWeight(String name, String kg);

  /// No description provided for @ovenRequested.
  ///
  /// In es, this message translates to:
  /// **'Para: {time}'**
  String ovenRequested(String time);

  /// No description provided for @ovenReadyAt.
  ///
  /// In es, this message translates to:
  /// **'Listo a las {time}'**
  String ovenReadyAt(String time);

  /// No description provided for @ovenFeePaid.
  ///
  /// In es, this message translates to:
  /// **'Pagado'**
  String get ovenFeePaid;

  /// No description provided for @ovenFeeDue.
  ///
  /// In es, this message translates to:
  /// **'Por pagar'**
  String get ovenFeeDue;

  /// No description provided for @ovenSettingsTitle.
  ///
  /// In es, this message translates to:
  /// **'Servicio de horno'**
  String get ovenSettingsTitle;

  /// No description provided for @ovenSettingsIntro.
  ///
  /// In es, this message translates to:
  /// **'Los clientes traen su platillo para hornearlo. El cobro es una base más un precio por kilo, según el tipo de platillo, y se registra como una venta con su ticket e impuestos.'**
  String get ovenSettingsIntro;

  /// No description provided for @ovenBranches.
  ///
  /// In es, this message translates to:
  /// **'Sucursales que reciben platillos'**
  String get ovenBranches;

  /// No description provided for @ovenFees.
  ///
  /// In es, this message translates to:
  /// **'Tipos de platillo y cobro'**
  String get ovenFees;

  /// No description provided for @ovenFeesEmpty.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay tipos de platillo. Agrega uno, por ejemplo Pavo o Pierna.'**
  String get ovenFeesEmpty;

  /// No description provided for @ovenFeeRuleText.
  ///
  /// In es, this message translates to:
  /// **'{base} + {perKg} por kilo · 1 kg = {oneKg}'**
  String ovenFeeRuleText(String base, String perKg, String oneKg);

  /// No description provided for @ovenFeeOff.
  ///
  /// In es, this message translates to:
  /// **'Apagado'**
  String get ovenFeeOff;

  /// No description provided for @ovenFeeAdd.
  ///
  /// In es, this message translates to:
  /// **'Agregar tipo de platillo'**
  String get ovenFeeAdd;

  /// No description provided for @ovenFeeEdit.
  ///
  /// In es, this message translates to:
  /// **'Cambiar tipo de platillo'**
  String get ovenFeeEdit;

  /// No description provided for @ovenFeeName.
  ///
  /// In es, this message translates to:
  /// **'Nombre (por ejemplo Pavo)'**
  String get ovenFeeName;

  /// No description provided for @ovenFeeBase.
  ///
  /// In es, this message translates to:
  /// **'Cobro base (\$)'**
  String get ovenFeeBase;

  /// No description provided for @ovenFeePerKg.
  ///
  /// In es, this message translates to:
  /// **'Precio por kilo (\$)'**
  String get ovenFeePerKg;

  /// No description provided for @ovenFeeIva.
  ///
  /// In es, this message translates to:
  /// **'IVA'**
  String get ovenFeeIva;

  /// No description provided for @ovenFeeActive.
  ///
  /// In es, this message translates to:
  /// **'Disponible en caja'**
  String get ovenFeeActive;

  /// No description provided for @ovenFeeExample.
  ///
  /// In es, this message translates to:
  /// **'1 kg cuesta {oneKg} · 3 kg cuestan {threeKg}'**
  String ovenFeeExample(String oneKg, String threeKg);

  /// No description provided for @ovenFeeIncomplete.
  ///
  /// In es, this message translates to:
  /// **'Escribe nombre, cobro base, precio por kilo e IVA'**
  String get ovenFeeIncomplete;

  /// No description provided for @ovenFeeSaved.
  ///
  /// In es, this message translates to:
  /// **'Tipo de platillo guardado'**
  String get ovenFeeSaved;

  /// No description provided for @ovenBadPhone.
  ///
  /// In es, this message translates to:
  /// **'Revisa el teléfono: de 7 a 20 números'**
  String get ovenBadPhone;

  /// No description provided for @ovenReceivedTag.
  ///
  /// In es, this message translates to:
  /// **'Recibido: ficha {tag}, {name}'**
  String ovenReceivedTag(String tag, String name);

  /// No description provided for @ovenReadyLine.
  ///
  /// In es, this message translates to:
  /// **'{description}\nListo a las {time} {phone}'**
  String ovenReadyLine(String description, String time, String phone);

  /// No description provided for @ovenBoardLine.
  ///
  /// In es, this message translates to:
  /// **'{name} · {kg} kg · para las {time}'**
  String ovenBoardLine(String name, String kg, String time);

  /// No description provided for @ovenFeeIvaOption.
  ///
  /// In es, this message translates to:
  /// **'{name} ({percent})'**
  String ovenFeeIvaOption(String name, String percent);

  /// No description provided for @navGroupGeneral.
  ///
  /// In es, this message translates to:
  /// **'General'**
  String get navGroupGeneral;

  /// No description provided for @navGroupOperations.
  ///
  /// In es, this message translates to:
  /// **'Operación'**
  String get navGroupOperations;

  /// No description provided for @navGroupCatalog.
  ///
  /// In es, this message translates to:
  /// **'Catálogo'**
  String get navGroupCatalog;

  /// No description provided for @navGroupAdmin.
  ///
  /// In es, this message translates to:
  /// **'Administración'**
  String get navGroupAdmin;

  /// No description provided for @catalogOptionKind.
  ///
  /// In es, this message translates to:
  /// **'Las variantes son'**
  String get catalogOptionKind;

  /// No description provided for @catalogOptionFlavor.
  ///
  /// In es, this message translates to:
  /// **'Sabor'**
  String get catalogOptionFlavor;

  /// No description provided for @catalogOptionSize.
  ///
  /// In es, this message translates to:
  /// **'Tamaño'**
  String get catalogOptionSize;

  /// No description provided for @catalogOptionFilling.
  ///
  /// In es, this message translates to:
  /// **'Relleno'**
  String get catalogOptionFilling;

  /// No description provided for @catalogOptionPresentation.
  ///
  /// In es, this message translates to:
  /// **'Presentación'**
  String get catalogOptionPresentation;

  /// No description provided for @catalogOptionOther.
  ///
  /// In es, this message translates to:
  /// **'Otra opción'**
  String get catalogOptionOther;

  /// No description provided for @catalogOptionKindHint.
  ///
  /// In es, this message translates to:
  /// **'En caja se eligen varios a la vez: 3 de vainilla y 2 de chocolate en un solo paso.'**
  String get catalogOptionKindHint;

  /// No description provided for @catalogVariantPhoto.
  ///
  /// In es, this message translates to:
  /// **'Foto de esta variante (opcional; si no, se usa la del producto)'**
  String get catalogVariantPhoto;

  /// No description provided for @saleOptionQuestionFlavor.
  ///
  /// In es, this message translates to:
  /// **'¿Qué sabor?'**
  String get saleOptionQuestionFlavor;

  /// No description provided for @saleOptionQuestionSize.
  ///
  /// In es, this message translates to:
  /// **'¿Qué tamaño?'**
  String get saleOptionQuestionSize;

  /// No description provided for @saleOptionQuestionFilling.
  ///
  /// In es, this message translates to:
  /// **'¿Qué relleno?'**
  String get saleOptionQuestionFilling;

  /// No description provided for @saleOptionQuestionPresentation.
  ///
  /// In es, this message translates to:
  /// **'¿Qué presentación?'**
  String get saleOptionQuestionPresentation;

  /// No description provided for @saleOptionQuestionOther.
  ///
  /// In es, this message translates to:
  /// **'Elige una opción'**
  String get saleOptionQuestionOther;

  /// No description provided for @saleOptionQuestionSeveral.
  ///
  /// In es, this message translates to:
  /// **'{question} Puedes elegir varios.'**
  String saleOptionQuestionSeveral(String question);

  /// No description provided for @saleOptionNoneYet.
  ///
  /// In es, this message translates to:
  /// **'Toca un sabor para sumarlo'**
  String get saleOptionNoneYet;

  /// No description provided for @saleOptionSummary.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 pieza} other{{count} piezas}} · {total}'**
  String saleOptionSummary(int count, String total);

  /// No description provided for @saleOptionAdd.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Agregar} =1{Agregar 1} other{Agregar {count}}}'**
  String saleOptionAdd(int count);

  /// No description provided for @ovenContainerFoil.
  ///
  /// In es, this message translates to:
  /// **'Charola de aluminio'**
  String get ovenContainerFoil;

  /// No description provided for @ovenContainerGlass.
  ///
  /// In es, this message translates to:
  /// **'Refractario'**
  String get ovenContainerGlass;

  /// No description provided for @ovenContainerClay.
  ///
  /// In es, this message translates to:
  /// **'Cazuela de barro'**
  String get ovenContainerClay;

  /// No description provided for @ovenContainerPot.
  ///
  /// In es, this message translates to:
  /// **'Olla'**
  String get ovenContainerPot;

  /// No description provided for @ovenContainerBag.
  ///
  /// In es, this message translates to:
  /// **'Bolsa para horno'**
  String get ovenContainerBag;

  /// No description provided for @ovenContainerLabel.
  ///
  /// In es, this message translates to:
  /// **'Recipiente'**
  String get ovenContainerLabel;

  /// No description provided for @ovenLid.
  ///
  /// In es, this message translates to:
  /// **'Trae tapa'**
  String get ovenLid;

  /// No description provided for @ovenLidShort.
  ///
  /// In es, this message translates to:
  /// **'trae tapa'**
  String get ovenLidShort;

  /// No description provided for @ovenTagNextFree.
  ///
  /// In es, this message translates to:
  /// **'Siguiente libre'**
  String get ovenTagNextFree;

  /// No description provided for @ovenTagNextFreeIn.
  ///
  /// In es, this message translates to:
  /// **'Siguiente libre en {branch}'**
  String ovenTagNextFreeIn(String branch);

  /// No description provided for @ovenTagTaken.
  ///
  /// In es, this message translates to:
  /// **'La ficha {tag} ya está en el horno'**
  String ovenTagTaken(String tag);

  /// No description provided for @ovenTagChange.
  ///
  /// In es, this message translates to:
  /// **'Cambiar'**
  String get ovenTagChange;

  /// No description provided for @ovenCustomerLabel.
  ///
  /// In es, this message translates to:
  /// **'Nombre del cliente *'**
  String get ovenCustomerLabel;

  /// No description provided for @ovenPhoneLabel.
  ///
  /// In es, this message translates to:
  /// **'Teléfono (para avisarle)'**
  String get ovenPhoneLabel;

  /// No description provided for @ovenPickupAt.
  ///
  /// In es, this message translates to:
  /// **'Lo recoge a las'**
  String get ovenPickupAt;

  /// No description provided for @ovenTimeOther.
  ///
  /// In es, this message translates to:
  /// **'Otra'**
  String get ovenTimeOther;

  /// No description provided for @ovenWhatDish.
  ///
  /// In es, this message translates to:
  /// **'¿Qué trae?'**
  String get ovenWhatDish;

  /// No description provided for @ovenOther.
  ///
  /// In es, this message translates to:
  /// **'Otro'**
  String get ovenOther;

  /// No description provided for @ovenOtherHint.
  ///
  /// In es, this message translates to:
  /// **'Escribe el platillo, p. ej. Lechón, Costillas'**
  String get ovenOtherHint;

  /// No description provided for @ovenChargeAs.
  ///
  /// In es, this message translates to:
  /// **'Cobrar como'**
  String get ovenChargeAs;

  /// No description provided for @ovenRuleRate.
  ///
  /// In es, this message translates to:
  /// **'{base} + {perKg}/kg'**
  String ovenRuleRate(String base, String perKg);

  /// No description provided for @ovenNotesLabel.
  ///
  /// In es, this message translates to:
  /// **'Observaciones'**
  String get ovenNotesLabel;

  /// No description provided for @ovenNotesHint.
  ///
  /// In es, this message translates to:
  /// **'Indicaciones del cliente'**
  String get ovenNotesHint;

  /// No description provided for @ovenNoteSeasoned.
  ///
  /// In es, this message translates to:
  /// **'Ya viene sazonado'**
  String get ovenNoteSeasoned;

  /// No description provided for @ovenNoteWellDone.
  ///
  /// In es, this message translates to:
  /// **'Bien dorado'**
  String get ovenNoteWellDone;

  /// No description provided for @ovenNoteCover.
  ///
  /// In es, this message translates to:
  /// **'Tapar con aluminio'**
  String get ovenNoteCover;

  /// No description provided for @ovenNoteFragile.
  ///
  /// In es, this message translates to:
  /// **'Recipiente frágil'**
  String get ovenNoteFragile;

  /// No description provided for @ovenNotesLine.
  ///
  /// In es, this message translates to:
  /// **'Obs.: {notes}'**
  String ovenNotesLine(String notes);

  /// No description provided for @ovenFeePending.
  ///
  /// In es, this message translates to:
  /// **'Elige el platillo y escribe el peso para ver el cobro'**
  String get ovenFeePending;

  /// No description provided for @ovenReceiveAndPrint.
  ///
  /// In es, this message translates to:
  /// **'Recibir e imprimir ficha {tag}'**
  String ovenReceiveAndPrint(String tag);

  /// No description provided for @ovenBoardLineNotes.
  ///
  /// In es, this message translates to:
  /// **'{line}\nObs.: {notes}'**
  String ovenBoardLineNotes(String line, String notes);

  /// No description provided for @catalogUntitledProduct.
  ///
  /// In es, this message translates to:
  /// **'Producto sin nombre'**
  String get catalogUntitledProduct;

  /// No description provided for @catalogSoldAtTill.
  ///
  /// In es, this message translates to:
  /// **'Se vende en caja'**
  String get catalogSoldAtTill;

  /// No description provided for @catalogPhotoChange.
  ///
  /// In es, this message translates to:
  /// **'Cambiar foto'**
  String get catalogPhotoChange;

  /// No description provided for @catalogPhotoRemoveShort.
  ///
  /// In es, this message translates to:
  /// **'Quitar'**
  String get catalogPhotoRemoveShort;

  /// No description provided for @catalogPhotoHint.
  ///
  /// In es, this message translates to:
  /// **'JPG, PNG o WebP de hasta 5 MB. Se ve en la caja y en el catálogo.'**
  String get catalogPhotoHint;

  /// No description provided for @catalogTaxesHint.
  ///
  /// In es, this message translates to:
  /// **'El precio de venta ya los incluye.'**
  String get catalogTaxesHint;

  /// No description provided for @catalogTillPreview.
  ///
  /// In es, this message translates to:
  /// **'Así se ve en la caja'**
  String get catalogTillPreview;

  /// No description provided for @catalogGeneral.
  ///
  /// In es, this message translates to:
  /// **'Información general'**
  String get catalogGeneral;

  /// No description provided for @catalogPricesTitle.
  ///
  /// In es, this message translates to:
  /// **'Presentaciones y precios'**
  String get catalogPricesTitle;

  /// No description provided for @catalogPricesHint.
  ///
  /// In es, this message translates to:
  /// **'Cada fila es lo que el cajero elige en la caja.'**
  String get catalogPricesHint;

  /// No description provided for @catalogCostShort.
  ///
  /// In es, this message translates to:
  /// **'Costo'**
  String get catalogCostShort;

  /// No description provided for @catalogMargin.
  ///
  /// In es, this message translates to:
  /// **'Margen'**
  String get catalogMargin;

  /// No description provided for @catalogMarginValue.
  ///
  /// In es, this message translates to:
  /// **'{percent}%'**
  String catalogMarginValue(String percent);

  /// No description provided for @catalogVariantDetails.
  ///
  /// In es, this message translates to:
  /// **'Detalles'**
  String get catalogVariantDetails;

  /// No description provided for @catalogVariantDetailsOf.
  ///
  /// In es, this message translates to:
  /// **'Detalles de “{name}”'**
  String catalogVariantDetailsOf(String name);

  /// No description provided for @catalogVariantDetailsNew.
  ///
  /// In es, this message translates to:
  /// **'Detalles de la nueva fila'**
  String get catalogVariantDetailsNew;

  /// No description provided for @catalogDayOldHint.
  ///
  /// In es, this message translates to:
  /// **'Baja el precio solo y lo manda a merma. Déjalo vacío si no aplica.'**
  String get catalogDayOldHint;

  /// No description provided for @catalogDayOldAfter.
  ///
  /// In es, this message translates to:
  /// **'Después de'**
  String get catalogDayOldAfter;

  /// No description provided for @catalogDayOldLower.
  ///
  /// In es, this message translates to:
  /// **'días, bajar'**
  String get catalogDayOldLower;

  /// No description provided for @catalogDayOldThen.
  ///
  /// In es, this message translates to:
  /// **'· A los'**
  String get catalogDayOldThen;

  /// No description provided for @catalogDayOldToWaste.
  ///
  /// In es, this message translates to:
  /// **'días, a merma.'**
  String get catalogDayOldToWaste;

  /// No description provided for @catalogDayOldClear.
  ///
  /// In es, this message translates to:
  /// **'Quitar regla'**
  String get catalogDayOldClear;

  /// No description provided for @catalogDayOldToday.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get catalogDayOldToday;

  /// No description provided for @catalogDayOldDiscountDay.
  ///
  /// In es, this message translates to:
  /// **'Día {days} · −{percent}%'**
  String catalogDayOldDiscountDay(int days, String percent);

  /// No description provided for @catalogDayOldWasteDay.
  ///
  /// In es, this message translates to:
  /// **'Día {days}'**
  String catalogDayOldWasteDay(int days);

  /// No description provided for @catalogDayOldWasteLabel.
  ///
  /// In es, this message translates to:
  /// **'Merma'**
  String get catalogDayOldWasteLabel;

  /// No description provided for @catalogPercentSuffix.
  ///
  /// In es, this message translates to:
  /// **'%'**
  String get catalogPercentSuffix;

  /// No description provided for @catalogUnsaved.
  ///
  /// In es, this message translates to:
  /// **'Cambios sin guardar'**
  String get catalogUnsaved;

  /// No description provided for @catalogSaveChanges.
  ///
  /// In es, this message translates to:
  /// **'Guardar cambios'**
  String get catalogSaveChanges;

  /// No description provided for @catalogCreateProduct.
  ///
  /// In es, this message translates to:
  /// **'Crear producto'**
  String get catalogCreateProduct;

  /// No description provided for @prodTabMake.
  ///
  /// In es, this message translates to:
  /// **'Producir'**
  String get prodTabMake;

  /// No description provided for @prodTabHistory.
  ///
  /// In es, this message translates to:
  /// **'Historial'**
  String get prodTabHistory;

  /// No description provided for @prodBakedToday.
  ///
  /// In es, this message translates to:
  /// **'Horneado hoy'**
  String get prodBakedToday;

  /// No description provided for @prodBakedTodaySub.
  ///
  /// In es, this message translates to:
  /// **'piezas · {count, plural, =1{1 registro} other{{count} registros}}'**
  String prodBakedTodaySub(int count);

  /// No description provided for @prodLow.
  ///
  /// In es, this message translates to:
  /// **'Por agotarse'**
  String get prodLow;

  /// No description provided for @prodLowSub.
  ///
  /// In es, this message translates to:
  /// **'productos con {count} o menos'**
  String prodLowSub(int count);

  /// No description provided for @prodOrders.
  ///
  /// In es, this message translates to:
  /// **'Pedidos para hoy'**
  String get prodOrders;

  /// No description provided for @prodOrdersSub.
  ///
  /// In es, this message translates to:
  /// **'piezas de {count, plural, =1{1 producto} other{{count} productos}}'**
  String prodOrdersSub(int count);

  /// No description provided for @prodSearch.
  ///
  /// In es, this message translates to:
  /// **'Buscar producto'**
  String get prodSearch;

  /// No description provided for @prodOnlyLow.
  ///
  /// In es, this message translates to:
  /// **'Solo por agotarse'**
  String get prodOnlyLow;

  /// No description provided for @prodInCase.
  ///
  /// In es, this message translates to:
  /// **'Vitrina {count}'**
  String prodInCase(int count);

  /// No description provided for @prodLeft.
  ///
  /// In es, this message translates to:
  /// **'Quedan {count}'**
  String prodLeft(int count);

  /// No description provided for @prodSoldOut.
  ///
  /// In es, this message translates to:
  /// **'Agotado'**
  String get prodSoldOut;

  /// No description provided for @prodOrderBadge.
  ///
  /// In es, this message translates to:
  /// **'Pedido {count}'**
  String prodOrderBadge(int count);

  /// No description provided for @prodTodayPlus.
  ///
  /// In es, this message translates to:
  /// **'Hoy +{count}'**
  String prodTodayPlus(int count);

  /// No description provided for @prodLast.
  ///
  /// In es, this message translates to:
  /// **'Último: {amount}'**
  String prodLast(String amount);

  /// No description provided for @prodLastNone.
  ///
  /// In es, this message translates to:
  /// **'Último: —'**
  String get prodLastNone;

  /// No description provided for @prodPieces.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 pieza} other{{count} piezas}}'**
  String prodPieces(int count);

  /// No description provided for @prodQtyUnit.
  ///
  /// In es, this message translates to:
  /// **'{qty} {unit}'**
  String prodQtyUnit(String qty, String unit);

  /// No description provided for @prodInCaseLine.
  ///
  /// In es, this message translates to:
  /// **'En vitrina {onHand} · hoy ya se hornearon {today}'**
  String prodInCaseLine(int onHand, int today);

  /// No description provided for @prodCountIn.
  ///
  /// In es, this message translates to:
  /// **'¿En qué lo cuentas?'**
  String get prodCountIn;

  /// No description provided for @prodPieceUnit.
  ///
  /// In es, this message translates to:
  /// **'Piezas'**
  String get prodPieceUnit;

  /// No description provided for @prodLess.
  ///
  /// In es, this message translates to:
  /// **'Uno menos'**
  String get prodLess;

  /// No description provided for @prodMore.
  ///
  /// In es, this message translates to:
  /// **'Uno más'**
  String get prodMore;

  /// No description provided for @prodErase.
  ///
  /// In es, this message translates to:
  /// **'Borrar'**
  String get prodErase;

  /// No description provided for @prodEquals.
  ///
  /// In es, this message translates to:
  /// **'= {count, plural, =1{1 pieza} other{{count} piezas}}'**
  String prodEquals(int count);

  /// No description provided for @prodEqualsRest.
  ///
  /// In es, this message translates to:
  /// **' entran a la vitrina con fecha de hoy.'**
  String get prodEqualsRest;

  /// No description provided for @prodNote.
  ///
  /// In es, this message translates to:
  /// **'Nota (opcional)'**
  String get prodNote;

  /// No description provided for @prodNoteHint.
  ///
  /// In es, this message translates to:
  /// **'Ej. salió quemada una orilla, se apartaron 2'**
  String get prodNoteHint;

  /// No description provided for @prodTypeNumber.
  ///
  /// In es, this message translates to:
  /// **'O teclea el número'**
  String get prodTypeNumber;

  /// No description provided for @prodTip.
  ///
  /// In es, this message translates to:
  /// **'¿Solo salieron 14? Elige Piezas y teclea 14. Las unidades (charola, rejilla…) se configuran en el catálogo de cada producto.'**
  String get prodTip;

  /// No description provided for @prodUndoHint.
  ///
  /// In es, this message translates to:
  /// **'Se puede deshacer durante 5 minutos desde Historial.'**
  String get prodUndoHint;

  /// No description provided for @prodRegister.
  ///
  /// In es, this message translates to:
  /// **'Registrar {amount} · {pieces} piezas'**
  String prodRegister(String amount, int pieces);

  /// No description provided for @prodRegisterPieces.
  ///
  /// In es, this message translates to:
  /// **'Registrar {count, plural, =1{1 pieza} other{{count} piezas}}'**
  String prodRegisterPieces(int count);

  /// No description provided for @prodToday.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get prodToday;

  /// No description provided for @prodYesterday.
  ///
  /// In es, this message translates to:
  /// **'Ayer'**
  String get prodYesterday;

  /// No description provided for @prodPickDate.
  ///
  /// In es, this message translates to:
  /// **'Elegir fecha'**
  String get prodPickDate;

  /// No description provided for @prodAllBakers.
  ///
  /// In es, this message translates to:
  /// **'Panadero: todos'**
  String get prodAllBakers;

  /// No description provided for @prodAllProducts.
  ///
  /// In es, this message translates to:
  /// **'Producto: todos'**
  String get prodAllProducts;

  /// No description provided for @prodLogTitle.
  ///
  /// In es, this message translates to:
  /// **'Registros del {date}'**
  String prodLogTitle(String date);

  /// No description provided for @prodLogCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 registro} other{{count} registros}} · {pieces} piezas'**
  String prodLogCount(int count, int pieces);

  /// No description provided for @prodEntryRest.
  ///
  /// In es, this message translates to:
  /// **' · {amount} · {who}'**
  String prodEntryRest(String amount, String who);

  /// No description provided for @prodNoteLine.
  ///
  /// In es, this message translates to:
  /// **'Nota: {note}'**
  String prodNoteLine(String note);

  /// No description provided for @prodUndoneBy.
  ///
  /// In es, this message translates to:
  /// **'Deshecho por {name}'**
  String prodUndoneBy(String name);

  /// No description provided for @prodCorrectedBy.
  ///
  /// In es, this message translates to:
  /// **'Corregido por {name}: «{reason}»'**
  String prodCorrectedBy(String name, String reason);

  /// No description provided for @prodPending.
  ///
  /// In es, this message translates to:
  /// **'Sin enviar al servidor'**
  String get prodPending;

  /// No description provided for @prodPiecesPlus.
  ///
  /// In es, this message translates to:
  /// **'+{count} pzas'**
  String prodPiecesPlus(int count);

  /// No description provided for @prodUndo.
  ///
  /// In es, this message translates to:
  /// **'Deshacer · {minutes} min'**
  String prodUndo(int minutes);

  /// No description provided for @prodCorrect.
  ///
  /// In es, this message translates to:
  /// **'Corregir'**
  String get prodCorrect;

  /// No description provided for @prodByProduct.
  ///
  /// In es, this message translates to:
  /// **'Por producto'**
  String get prodByProduct;

  /// No description provided for @prodProduct.
  ///
  /// In es, this message translates to:
  /// **'Producto'**
  String get prodProduct;

  /// No description provided for @prodBaked.
  ///
  /// In es, this message translates to:
  /// **'Horneado'**
  String get prodBaked;

  /// No description provided for @prodSold.
  ///
  /// In es, this message translates to:
  /// **'Vendido'**
  String get prodSold;

  /// No description provided for @prodRules.
  ///
  /// In es, this message translates to:
  /// **'Reglas'**
  String get prodRules;

  /// No description provided for @prodRule1.
  ///
  /// In es, this message translates to:
  /// **'• Cada quien puede deshacer su registro durante 5 minutos.'**
  String get prodRule1;

  /// No description provided for @prodRule2.
  ///
  /// In es, this message translates to:
  /// **'• Después, solo el gerente corrige, con motivo; el cambio queda marcado y en auditoría.'**
  String get prodRule2;

  /// No description provided for @prodOffline.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión: solo se ven los registros de esta caja que aún no se envían.'**
  String get prodOffline;

  /// No description provided for @prodNoEntries.
  ///
  /// In es, this message translates to:
  /// **'No hay registros este día'**
  String get prodNoEntries;

  /// No description provided for @prodCorrectTitle.
  ///
  /// In es, this message translates to:
  /// **'Corregir registro'**
  String get prodCorrectTitle;

  /// No description provided for @prodCorrectBody.
  ///
  /// In es, this message translates to:
  /// **'Se quitarán {pieces} piezas de {name} del inventario. Si la cantidad era otra, regístrala de nuevo en Producir.'**
  String prodCorrectBody(int pieces, String name);

  /// No description provided for @prodReason.
  ///
  /// In es, this message translates to:
  /// **'Motivo *'**
  String get prodReason;

  /// No description provided for @prodRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar registro'**
  String get prodRemove;

  /// No description provided for @catalogUnits.
  ///
  /// In es, this message translates to:
  /// **'Unidades de producción'**
  String get catalogUnits;

  /// No description provided for @catalogUnitsHint.
  ///
  /// In es, this message translates to:
  /// **'Cómo cuentan los panaderos lo que sale del horno. Al registrar producción eligen una de estas o piezas sueltas.'**
  String get catalogUnitsHint;

  /// No description provided for @catalogBakeUnitPiece.
  ///
  /// In es, this message translates to:
  /// **'Pieza · 1'**
  String get catalogBakeUnitPiece;

  /// No description provided for @catalogUnitAlways.
  ///
  /// In es, this message translates to:
  /// **'Siempre disponible'**
  String get catalogUnitAlways;

  /// No description provided for @catalogUnitNameHint.
  ///
  /// In es, this message translates to:
  /// **'Ej. Charola, Rejilla, Bolsa de 10'**
  String get catalogUnitNameHint;

  /// No description provided for @catalogUnitPiecesSuffix.
  ///
  /// In es, this message translates to:
  /// **'pzas'**
  String get catalogUnitPiecesSuffix;

  /// No description provided for @catalogUnitDefault.
  ///
  /// In es, this message translates to:
  /// **'La que aparece elegida'**
  String get catalogUnitDefault;

  /// No description provided for @catalogUnitRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar unidad'**
  String get catalogUnitRemove;

  /// No description provided for @catalogUnitAdd.
  ///
  /// In es, this message translates to:
  /// **'Agregar unidad'**
  String get catalogUnitAdd;

  /// No description provided for @catalogUnitsToCategory.
  ///
  /// In es, this message translates to:
  /// **'Aplicar a toda la categoría'**
  String get catalogUnitsToCategory;

  /// No description provided for @catalogUnitsInvalid.
  ///
  /// In es, this message translates to:
  /// **'Revisa las unidades: cada una lleva nombre, de 2 a 1000 piezas, sin repetir y sin llamarse Pieza'**
  String get catalogUnitsInvalid;

  /// No description provided for @invReasonBurntHint.
  ///
  /// In es, this message translates to:
  /// **'Salió mal del horno'**
  String get invReasonBurntHint;

  /// No description provided for @invReasonExpiredHint.
  ///
  /// In es, this message translates to:
  /// **'Pasó su regla'**
  String get invReasonExpiredHint;

  /// No description provided for @invReasonDamagedHint.
  ///
  /// In es, this message translates to:
  /// **'Se cayó o aplastó'**
  String get invReasonDamagedHint;

  /// No description provided for @invReasonUnsoldHint.
  ///
  /// In es, this message translates to:
  /// **'Fin del día'**
  String get invReasonUnsoldHint;

  /// No description provided for @invDueHint.
  ///
  /// In es, this message translates to:
  /// **'Ya pasaron los días de su regla. Agrupado por producto.'**
  String get invDueHint;

  /// No description provided for @invConfirmAll.
  ///
  /// In es, this message translates to:
  /// **'Confirmar todo · {count}'**
  String invConfirmAll(int count);

  /// No description provided for @invConfirmN.
  ///
  /// In es, this message translates to:
  /// **'Confirmar {count}'**
  String invConfirmN(int count);

  /// No description provided for @invNothingDue.
  ///
  /// In es, this message translates to:
  /// **'Nada para merma hoy'**
  String get invNothingDue;

  /// No description provided for @invDueLine.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 pieza} other{{count} piezas}} · hechas el {days}'**
  String invDueLine(int count, String days);

  /// No description provided for @invDueTapHint.
  ///
  /// In es, this message translates to:
  /// **'Toca un producto para ver cada lote y confirmar solo algunos (si alguno ya se vendió).'**
  String get invDueTapHint;

  /// No description provided for @invInCase.
  ///
  /// In es, this message translates to:
  /// **'En vitrina'**
  String get invInCase;

  /// No description provided for @invInCaseSub.
  ///
  /// In es, this message translates to:
  /// **'{fresh} frescas · {dayOld} del día anterior'**
  String invInCaseSub(int fresh, int dayOld);

  /// No description provided for @invDueSub.
  ///
  /// In es, this message translates to:
  /// **'piezas · {count, plural, =1{1 producto} other{{count} productos}}'**
  String invDueSub(int count);

  /// No description provided for @invDayOldSub.
  ///
  /// In es, this message translates to:
  /// **'piezas con descuento'**
  String get invDayOldSub;

  /// No description provided for @invWasteSub.
  ///
  /// In es, this message translates to:
  /// **'Quemado, dañado, caducado…'**
  String get invWasteSub;

  /// No description provided for @invCountSub.
  ///
  /// In es, this message translates to:
  /// **'Por categoría, con lo esperado'**
  String get invCountSub;

  /// No description provided for @invDueTag.
  ///
  /// In es, this message translates to:
  /// **'{count} para merma'**
  String invDueTag(int count);

  /// No description provided for @invDueLotsHint.
  ///
  /// In es, this message translates to:
  /// **'Desmarca los lotes que ya no están (por ejemplo, si se vendieron).'**
  String get invDueLotsHint;

  /// No description provided for @invStepProduct.
  ///
  /// In es, this message translates to:
  /// **'1 · ¿Qué producto?'**
  String get invStepProduct;

  /// No description provided for @invStepReason.
  ///
  /// In es, this message translates to:
  /// **'2 · ¿Por qué?'**
  String get invStepReason;

  /// No description provided for @invStepQty.
  ///
  /// In es, this message translates to:
  /// **'3 · ¿Cuántas piezas?'**
  String get invStepQty;

  /// No description provided for @invOfOnHand.
  ///
  /// In es, this message translates to:
  /// **'piezas de {count}'**
  String invOfOnHand(int count);

  /// No description provided for @invAll.
  ///
  /// In es, this message translates to:
  /// **'Todas'**
  String get invAll;

  /// No description provided for @invTooBig.
  ///
  /// In es, this message translates to:
  /// **'Más de {count} piezas: pide al gerente que la registre.'**
  String invTooBig(int count);

  /// No description provided for @invWasteSummary.
  ///
  /// In es, this message translates to:
  /// **'{name} · {count, plural, =1{1 pieza} other{{count} piezas}} · {reason}. Sale de las piezas más viejas.'**
  String invWasteSummary(String name, int count, String reason);

  /// No description provided for @invOldestFirst.
  ///
  /// In es, this message translates to:
  /// **'Se descuenta de las piezas más viejas primero'**
  String get invOldestFirst;

  /// No description provided for @invBigHint.
  ///
  /// In es, this message translates to:
  /// **'Más de {count} piezas en una merma: solo el gerente.'**
  String invBigHint(int count);

  /// No description provided for @invSaveWaste.
  ///
  /// In es, this message translates to:
  /// **'Registrar merma · {count, plural, =1{1 pieza} other{{count} piezas}}'**
  String invSaveWaste(int count);

  /// No description provided for @invCatProgress.
  ///
  /// In es, this message translates to:
  /// **'{name} · {done}/{total}'**
  String invCatProgress(String name, int done, int total);

  /// No description provided for @invNotCounted.
  ///
  /// In es, this message translates to:
  /// **'Sin contar'**
  String get invNotCounted;

  /// No description provided for @invMatches.
  ///
  /// In es, this message translates to:
  /// **'✓ Cuadra'**
  String get invMatches;

  /// No description provided for @invMissing.
  ///
  /// In es, this message translates to:
  /// **'Faltan {count}'**
  String invMissing(int count);

  /// No description provided for @invExtra.
  ///
  /// In es, this message translates to:
  /// **'Sobran {count}'**
  String invExtra(int count);

  /// No description provided for @invExpected.
  ///
  /// In es, this message translates to:
  /// **'Esperado {count}'**
  String invExpected(int count);

  /// No description provided for @invCounted.
  ///
  /// In es, this message translates to:
  /// **'Contado'**
  String get invCounted;

  /// No description provided for @invReviewTitle.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 producto contado} other{{count} productos contados}} · {diffs, plural, =0{sin diferencias} =1{1 diferencia} other{{diffs} diferencias}}'**
  String invReviewTitle(int count, int diffs);

  /// No description provided for @invAllMatch.
  ///
  /// In es, this message translates to:
  /// **'Todo cuadra con lo esperado.'**
  String get invAllMatch;

  /// No description provided for @invDiffLine.
  ///
  /// In es, this message translates to:
  /// **'esperado {expected} · contado {counted}'**
  String invDiffLine(int expected, int counted);

  /// No description provided for @invReviewHint.
  ///
  /// In es, this message translates to:
  /// **'Al confirmar, el inventario queda como lo contaste y cada diferencia queda en auditoría.'**
  String get invReviewHint;

  /// No description provided for @invCurrent.
  ///
  /// In es, this message translates to:
  /// **'{name} · esperado {count}'**
  String invCurrent(String name, int count);

  /// No description provided for @invTakeExpected.
  ///
  /// In es, this message translates to:
  /// **'= {count}'**
  String invTakeExpected(int count);

  /// No description provided for @invNext.
  ///
  /// In es, this message translates to:
  /// **'Siguiente'**
  String get invNext;

  /// No description provided for @invAllCats.
  ///
  /// In es, this message translates to:
  /// **'Todo'**
  String get invAllCats;

  /// No description provided for @invBlind.
  ///
  /// In es, this message translates to:
  /// **'Conteo a ciegas'**
  String get invBlind;

  /// No description provided for @invCountedOf.
  ///
  /// In es, this message translates to:
  /// **'{done} de {total} contados'**
  String invCountedOf(int done, int total);

  /// No description provided for @invBack.
  ///
  /// In es, this message translates to:
  /// **'Volver'**
  String get invBack;

  /// No description provided for @invConfirmCount.
  ///
  /// In es, this message translates to:
  /// **'Confirmar conteo'**
  String get invConfirmCount;

  /// No description provided for @invReview.
  ///
  /// In es, this message translates to:
  /// **'Revisar diferencias'**
  String get invReview;

  /// No description provided for @invAllBranches.
  ///
  /// In es, this message translates to:
  /// **'Sucursal: todas'**
  String get invAllBranches;

  /// No description provided for @invPeriodToday.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get invPeriodToday;

  /// No description provided for @invPeriodWeek.
  ///
  /// In es, this message translates to:
  /// **'Últimos 7 días'**
  String get invPeriodWeek;

  /// No description provided for @invPeriodMonth.
  ///
  /// In es, this message translates to:
  /// **'Últimos 30 días'**
  String get invPeriodMonth;

  /// No description provided for @invTabSummary.
  ///
  /// In es, this message translates to:
  /// **'Resumen'**
  String get invTabSummary;

  /// No description provided for @invTabMoves.
  ///
  /// In es, this message translates to:
  /// **'Movimientos'**
  String get invTabMoves;

  /// No description provided for @invTabCounts.
  ///
  /// In es, this message translates to:
  /// **'Conteos'**
  String get invTabCounts;

  /// No description provided for @invKpiValue.
  ///
  /// In es, this message translates to:
  /// **'Valor en vitrina'**
  String get invKpiValue;

  /// No description provided for @invKpiValueSub.
  ///
  /// In es, this message translates to:
  /// **'a costo, lo que hay ahora'**
  String get invKpiValueSub;

  /// No description provided for @invKpiValueMissing.
  ///
  /// In es, this message translates to:
  /// **'a costo · {count, plural, =1{1 producto sin costo} other{{count} productos sin costo}}'**
  String invKpiValueMissing(int count);

  /// No description provided for @invKpiWaste.
  ///
  /// In es, this message translates to:
  /// **'Merma del periodo'**
  String get invKpiWaste;

  /// No description provided for @invKpiWastePieces.
  ///
  /// In es, this message translates to:
  /// **'{count} piezas'**
  String invKpiWastePieces(int count);

  /// No description provided for @invKpiWastePct.
  ///
  /// In es, this message translates to:
  /// **'{count} piezas · {pct}% de lo horneado'**
  String invKpiWastePct(int count, String pct);

  /// No description provided for @invPieces.
  ///
  /// In es, this message translates to:
  /// **'{count} pzas'**
  String invPieces(int count);

  /// No description provided for @invKpiCheck.
  ///
  /// In es, this message translates to:
  /// **'Revisión nocturna'**
  String get invKpiCheck;

  /// No description provided for @invCheckOk.
  ///
  /// In es, this message translates to:
  /// **'✓ Correcta'**
  String get invCheckOk;

  /// No description provided for @invByReason.
  ///
  /// In es, this message translates to:
  /// **'Merma por motivo'**
  String get invByReason;

  /// No description provided for @invByReasonHint.
  ///
  /// In es, this message translates to:
  /// **'Piezas en el periodo'**
  String get invByReasonHint;

  /// No description provided for @invTopWaste.
  ///
  /// In es, this message translates to:
  /// **'Más merma: {list}'**
  String invTopWaste(String list);

  /// No description provided for @invTransferFlagged.
  ///
  /// In es, this message translates to:
  /// **'No coincide'**
  String get invTransferFlagged;

  /// No description provided for @invTransferOnTheWay.
  ///
  /// In es, this message translates to:
  /// **'En camino'**
  String get invTransferOnTheWay;

  /// No description provided for @invTransferDone.
  ///
  /// In es, this message translates to:
  /// **'Recibida'**
  String get invTransferDone;

  /// No description provided for @invLatestMoves.
  ///
  /// In es, this message translates to:
  /// **'Últimos movimientos'**
  String get invLatestMoves;

  /// No description provided for @invLevelsTitle.
  ///
  /// In es, this message translates to:
  /// **'Existencias por producto'**
  String get invLevelsTitle;

  /// No description provided for @invOnlyDue.
  ///
  /// In es, this message translates to:
  /// **'Solo con merma'**
  String get invOnlyDue;

  /// No description provided for @invValue.
  ///
  /// In es, this message translates to:
  /// **'Valor'**
  String get invValue;

  /// No description provided for @invLevelsHint.
  ///
  /// In es, this message translates to:
  /// **'Toca un producto para ver todos sus movimientos.'**
  String get invLevelsHint;

  /// No description provided for @invCountsHint.
  ///
  /// In es, this message translates to:
  /// **'Ajustes por conteo: cada diferencia que se confirmó al contar.'**
  String get invCountsHint;

  /// No description provided for @tuTitle.
  ///
  /// In es, this message translates to:
  /// **'Turnos y cortes'**
  String get tuTitle;

  /// No description provided for @tuSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Cada apertura y cierre de caja, con su corte Z y su diferencia'**
  String get tuSubtitle;

  /// No description provided for @tuTabShifts.
  ///
  /// In es, this message translates to:
  /// **'Turnos'**
  String get tuTabShifts;

  /// No description provided for @tuTabDifferences.
  ///
  /// In es, this message translates to:
  /// **'Diferencias'**
  String get tuTabDifferences;

  /// No description provided for @tuToday.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get tuToday;

  /// No description provided for @tuYesterday.
  ///
  /// In es, this message translates to:
  /// **'Ayer'**
  String get tuYesterday;

  /// No description provided for @tuWeek.
  ///
  /// In es, this message translates to:
  /// **'7 días'**
  String get tuWeek;

  /// No description provided for @tuMonth.
  ///
  /// In es, this message translates to:
  /// **'Este mes'**
  String get tuMonth;

  /// No description provided for @tuRange.
  ///
  /// In es, this message translates to:
  /// **'Rango'**
  String get tuRange;

  /// No description provided for @tuAll.
  ///
  /// In es, this message translates to:
  /// **'Todos'**
  String get tuAll;

  /// No description provided for @tuOpen.
  ///
  /// In es, this message translates to:
  /// **'Abiertos'**
  String get tuOpen;

  /// No description provided for @tuToReview.
  ///
  /// In es, this message translates to:
  /// **'Por revisar'**
  String get tuToReview;

  /// No description provided for @tuSearch.
  ///
  /// In es, this message translates to:
  /// **'Cajero(a) o corte Z'**
  String get tuSearch;

  /// No description provided for @tuKpiOpen.
  ///
  /// In es, this message translates to:
  /// **'Cajas abiertas ahora'**
  String get tuKpiOpen;

  /// No description provided for @tuKpiOpenNone.
  ///
  /// In es, this message translates to:
  /// **'Ninguna caja abierta'**
  String get tuKpiOpenNone;

  /// No description provided for @tuKpiOpenSub.
  ///
  /// In es, this message translates to:
  /// **'{branch} · desde {time}'**
  String tuKpiOpenSub(String branch, String time);

  /// No description provided for @tuKpiSold.
  ///
  /// In es, this message translates to:
  /// **'Vendido en los turnos'**
  String get tuKpiSold;

  /// No description provided for @tuKpiSoldSub.
  ///
  /// In es, this message translates to:
  /// **'{shifts} turnos · {sales} ventas'**
  String tuKpiSoldSub(String shifts, String sales);

  /// No description provided for @tuKpiNet.
  ///
  /// In es, this message translates to:
  /// **'Diferencia neta'**
  String get tuKpiNet;

  /// No description provided for @tuKpiNetSub.
  ///
  /// In es, this message translates to:
  /// **'faltantes {short} · sobrantes {over}'**
  String tuKpiNetSub(String short, String over);

  /// No description provided for @tuKpiExact.
  ///
  /// In es, this message translates to:
  /// **'Cortes exactos'**
  String get tuKpiExact;

  /// No description provided for @tuKpiExactValue.
  ///
  /// In es, this message translates to:
  /// **'{exact} de {total}'**
  String tuKpiExactValue(String exact, String total);

  /// No description provided for @tuKpiExactSub.
  ///
  /// In es, this message translates to:
  /// **'{pending} por revisar'**
  String tuKpiExactSub(String pending);

  /// No description provided for @tuStatusOpen.
  ///
  /// In es, this message translates to:
  /// **'Abierto'**
  String get tuStatusOpen;

  /// No description provided for @tuStatusClosed.
  ///
  /// In es, this message translates to:
  /// **'Cerrado'**
  String get tuStatusClosed;

  /// No description provided for @tuStatusReview.
  ///
  /// In es, this message translates to:
  /// **'Por revisar'**
  String get tuStatusReview;

  /// No description provided for @tuStatusReviewed.
  ///
  /// In es, this message translates to:
  /// **'Revisado'**
  String get tuStatusReviewed;

  /// No description provided for @tuColStatus.
  ///
  /// In es, this message translates to:
  /// **'Estado'**
  String get tuColStatus;

  /// No description provided for @tuColCorte.
  ///
  /// In es, this message translates to:
  /// **'Corte'**
  String get tuColCorte;

  /// No description provided for @tuColOpened.
  ///
  /// In es, this message translates to:
  /// **'Abrió'**
  String get tuColOpened;

  /// No description provided for @tuColCashier.
  ///
  /// In es, this message translates to:
  /// **'Cajero(a)'**
  String get tuColCashier;

  /// No description provided for @tuColSold.
  ///
  /// In es, this message translates to:
  /// **'Vendido'**
  String get tuColSold;

  /// No description provided for @tuColExpected.
  ///
  /// In es, this message translates to:
  /// **'Esperado'**
  String get tuColExpected;

  /// No description provided for @tuColCounted.
  ///
  /// In es, this message translates to:
  /// **'Contado'**
  String get tuColCounted;

  /// No description provided for @tuColDiff.
  ///
  /// In es, this message translates to:
  /// **'Diferencia'**
  String get tuColDiff;

  /// No description provided for @tuInProgress.
  ///
  /// In es, this message translates to:
  /// **'en curso · {duration}'**
  String tuInProgress(String duration);

  /// No description provided for @tuClosesAt.
  ///
  /// In es, this message translates to:
  /// **'cierra {time} · {duration}'**
  String tuClosesAt(String time, String duration);

  /// No description provided for @tuSalesCount.
  ///
  /// In es, this message translates to:
  /// **'{count} ventas'**
  String tuSalesCount(String count);

  /// No description provided for @tuNow.
  ///
  /// In es, this message translates to:
  /// **'ahora'**
  String get tuNow;

  /// No description provided for @tuDuration.
  ///
  /// In es, this message translates to:
  /// **'{h} h {m} m'**
  String tuDuration(String h, String m);

  /// No description provided for @tuTill.
  ///
  /// In es, this message translates to:
  /// **'Caja {number}'**
  String tuTill(String number);

  /// No description provided for @tuBranchTill.
  ///
  /// In es, this message translates to:
  /// **'{branch} · {till}'**
  String tuBranchTill(String branch, String till);

  /// No description provided for @tuHint.
  ///
  /// In es, this message translates to:
  /// **'Toca un turno para ver su resumen. El turno abierto muestra lo que debería haber en caja en este momento.'**
  String get tuHint;

  /// No description provided for @tuPanelEmpty.
  ///
  /// In es, this message translates to:
  /// **'Elige un turno para ver su resumen'**
  String get tuPanelEmpty;

  /// No description provided for @tuShort.
  ///
  /// In es, this message translates to:
  /// **'Faltan en caja'**
  String get tuShort;

  /// No description provided for @tuOver.
  ///
  /// In es, this message translates to:
  /// **'Sobran en caja'**
  String get tuOver;

  /// No description provided for @tuExact.
  ///
  /// In es, this message translates to:
  /// **'Cuadró exacto'**
  String get tuExact;

  /// No description provided for @tuShouldHave.
  ///
  /// In es, this message translates to:
  /// **'Debería haber en caja ahora'**
  String get tuShouldHave;

  /// No description provided for @tuExpectedCounted.
  ///
  /// In es, this message translates to:
  /// **'Esperado {expected} · contado {counted}'**
  String tuExpectedCounted(String expected, String counted);

  /// No description provided for @tuFloat.
  ///
  /// In es, this message translates to:
  /// **'Fondo inicial'**
  String get tuFloat;

  /// No description provided for @tuCashSales.
  ///
  /// In es, this message translates to:
  /// **'+ Ventas en efectivo ({count})'**
  String tuCashSales(String count);

  /// No description provided for @tuPrepaid.
  ///
  /// In es, this message translates to:
  /// **'+ Anticipos de pedidos'**
  String get tuPrepaid;

  /// No description provided for @tuCashIn.
  ///
  /// In es, this message translates to:
  /// **'+ Entradas'**
  String get tuCashIn;

  /// No description provided for @tuCashOut.
  ///
  /// In es, this message translates to:
  /// **'− Salidas'**
  String get tuCashOut;

  /// No description provided for @tuCashRefunds.
  ///
  /// In es, this message translates to:
  /// **'− Devoluciones en efectivo'**
  String get tuCashRefunds;

  /// No description provided for @tuExpectedTotal.
  ///
  /// In es, this message translates to:
  /// **'= Esperado en caja'**
  String get tuExpectedTotal;

  /// No description provided for @tuCounted.
  ///
  /// In es, this message translates to:
  /// **'Contado'**
  String get tuCounted;

  /// No description provided for @tuHintFloat.
  ///
  /// In es, this message translates to:
  /// **'Pista: lo contado es igual al fondo. ¿Se retiró el efectivo antes de contar?'**
  String get tuHintFloat;

  /// No description provided for @tuWithinTolerance.
  ///
  /// In es, this message translates to:
  /// **'Dentro de la tolerancia ({amount})'**
  String tuWithinTolerance(String amount);

  /// No description provided for @tuOverTolerance.
  ///
  /// In es, this message translates to:
  /// **'Fuera de la tolerancia ({amount})'**
  String tuOverTolerance(String amount);

  /// No description provided for @tuReview.
  ///
  /// In es, this message translates to:
  /// **'Revisar diferencia'**
  String get tuReview;

  /// No description provided for @tuOpenCorte.
  ///
  /// In es, this message translates to:
  /// **'Ver corte completo'**
  String get tuOpenCorte;

  /// No description provided for @tuZTicket.
  ///
  /// In es, this message translates to:
  /// **'Ticket del corte Z'**
  String get tuZTicket;

  /// No description provided for @tuOpenedBy.
  ///
  /// In es, this message translates to:
  /// **'Abrió'**
  String get tuOpenedBy;

  /// No description provided for @tuClosedBy.
  ///
  /// In es, this message translates to:
  /// **'Cerró'**
  String get tuClosedBy;

  /// No description provided for @tuNetSale.
  ///
  /// In es, this message translates to:
  /// **'Venta neta'**
  String get tuNetSale;

  /// No description provided for @tuStillOpen.
  ///
  /// In es, this message translates to:
  /// **'Todavía abierto'**
  String get tuStillOpen;

  /// No description provided for @tuWhoAt.
  ///
  /// In es, this message translates to:
  /// **'{name} · {time}'**
  String tuWhoAt(String name, String time);

  /// No description provided for @tuFolios.
  ///
  /// In es, this message translates to:
  /// **'Folios {first} a {last}'**
  String tuFolios(String first, String last);

  /// No description provided for @tuFloatOf.
  ///
  /// In es, this message translates to:
  /// **'fondo {amount}'**
  String tuFloatOf(String amount);

  /// No description provided for @tuAvgTicket.
  ///
  /// In es, this message translates to:
  /// **'ticket promedio {amount}'**
  String tuAvgTicket(String amount);

  /// No description provided for @tuCashSection.
  ///
  /// In es, this message translates to:
  /// **'Cuadre de efectivo'**
  String get tuCashSection;

  /// No description provided for @tuPaymentsSection.
  ///
  /// In es, this message translates to:
  /// **'Ventas por forma de pago'**
  String get tuPaymentsSection;

  /// No description provided for @tuPayCash.
  ///
  /// In es, this message translates to:
  /// **'Efectivo'**
  String get tuPayCash;

  /// No description provided for @tuPayPrepaid.
  ///
  /// In es, this message translates to:
  /// **'Saldo a favor (pedidos)'**
  String get tuPayPrepaid;

  /// No description provided for @tuPaySales.
  ///
  /// In es, this message translates to:
  /// **'{method} · {count} ventas'**
  String tuPaySales(String method, String count);

  /// No description provided for @tuCountClose.
  ///
  /// In es, this message translates to:
  /// **'Conteo al cierre'**
  String get tuCountClose;

  /// No description provided for @tuCountOpen.
  ///
  /// In es, this message translates to:
  /// **'Conteo al abrir'**
  String get tuCountOpen;

  /// No description provided for @tuDenomination.
  ///
  /// In es, this message translates to:
  /// **'Denominación'**
  String get tuDenomination;

  /// No description provided for @tuPieces.
  ///
  /// In es, this message translates to:
  /// **'Piezas'**
  String get tuPieces;

  /// No description provided for @tuAmount.
  ///
  /// In es, this message translates to:
  /// **'Importe'**
  String get tuAmount;

  /// No description provided for @tuTotal.
  ///
  /// In es, this message translates to:
  /// **'Total'**
  String get tuTotal;

  /// No description provided for @tuTaxes.
  ///
  /// In es, this message translates to:
  /// **'Impuestos'**
  String get tuTaxes;

  /// No description provided for @tuTaxLine.
  ///
  /// In es, this message translates to:
  /// **'{kind} {rate}%'**
  String tuTaxLine(String kind, String rate);

  /// No description provided for @tuTimeline.
  ///
  /// In es, this message translates to:
  /// **'Línea de tiempo'**
  String get tuTimeline;

  /// No description provided for @tuEvOpened.
  ///
  /// In es, this message translates to:
  /// **'Abrió {name} · fondo {amount}'**
  String tuEvOpened(String name, String amount);

  /// No description provided for @tuEvClosed.
  ///
  /// In es, this message translates to:
  /// **'Cerró {name} · contó {amount}'**
  String tuEvClosed(String name, String amount);

  /// No description provided for @tuEvRefund.
  ///
  /// In es, this message translates to:
  /// **'Devolución · {folio}'**
  String tuEvRefund(String folio);

  /// No description provided for @tuEvPrepaid.
  ///
  /// In es, this message translates to:
  /// **'Anticipo · {name}'**
  String tuEvPrepaid(String name);

  /// No description provided for @tuDiscountsLine.
  ///
  /// In es, this message translates to:
  /// **'Descuentos {discounts} · cancelaciones {voids} · devoluciones {refunds}'**
  String tuDiscountsLine(String discounts, String voids, String refunds);

  /// No description provided for @tuReviewTitle.
  ///
  /// In es, this message translates to:
  /// **'Revisar {label}'**
  String tuReviewTitle(String label);

  /// No description provided for @tuReviewDiff.
  ///
  /// In es, this message translates to:
  /// **'{label} · {amount} · {name}'**
  String tuReviewDiff(String label, String amount, String name);

  /// No description provided for @tuReviewWhat.
  ///
  /// In es, this message translates to:
  /// **'¿Qué pasó?'**
  String get tuReviewWhat;

  /// No description provided for @tuReasonCountError.
  ///
  /// In es, this message translates to:
  /// **'Error de conteo'**
  String get tuReasonCountError;

  /// No description provided for @tuReasonWrongChange.
  ///
  /// In es, this message translates to:
  /// **'Cambio mal dado'**
  String get tuReasonWrongChange;

  /// No description provided for @tuReasonWithdrawal.
  ///
  /// In es, this message translates to:
  /// **'Retiro sin registrar'**
  String get tuReasonWithdrawal;

  /// No description provided for @tuReasonOther.
  ///
  /// In es, this message translates to:
  /// **'Otro'**
  String get tuReasonOther;

  /// No description provided for @tuReviewNote.
  ///
  /// In es, this message translates to:
  /// **'Nota'**
  String get tuReviewNote;

  /// No description provided for @tuReviewNoteRequired.
  ///
  /// In es, this message translates to:
  /// **'Escribe qué pasó: la diferencia pasa la tolerancia'**
  String get tuReviewNoteRequired;

  /// No description provided for @tuChargeStaff.
  ///
  /// In es, this message translates to:
  /// **'Descontar a {name} (queda en su historial)'**
  String tuChargeStaff(String name);

  /// No description provided for @tuMarkReviewed.
  ///
  /// In es, this message translates to:
  /// **'Marcar como revisada'**
  String get tuMarkReviewed;

  /// No description provided for @tuReviewAudit.
  ///
  /// In es, this message translates to:
  /// **'Queda en Auditoría con tu nombre y la hora.'**
  String get tuReviewAudit;

  /// No description provided for @tuReviewedBy.
  ///
  /// In es, this message translates to:
  /// **'Revisada por {name} · {reason}'**
  String tuReviewedBy(String name, String reason);

  /// No description provided for @tuCharged.
  ///
  /// In es, this message translates to:
  /// **'Descontada al cajero(a)'**
  String get tuCharged;

  /// No description provided for @tuDiffByDay.
  ///
  /// In es, this message translates to:
  /// **'Diferencia por día'**
  String get tuDiffByDay;

  /// No description provided for @tuShortLegend.
  ///
  /// In es, this message translates to:
  /// **'faltante'**
  String get tuShortLegend;

  /// No description provided for @tuOverLegend.
  ///
  /// In es, this message translates to:
  /// **'sobrante'**
  String get tuOverLegend;

  /// No description provided for @tuQueue.
  ///
  /// In es, this message translates to:
  /// **'Por revisar ({count})'**
  String tuQueue(String count);

  /// No description provided for @tuReviewedList.
  ///
  /// In es, this message translates to:
  /// **'Revisadas'**
  String get tuReviewedList;

  /// No description provided for @tuByCashier.
  ///
  /// In es, this message translates to:
  /// **'Por cajero(a)'**
  String get tuByCashier;

  /// No description provided for @tuShifts.
  ///
  /// In es, this message translates to:
  /// **'Turnos'**
  String get tuShifts;

  /// No description provided for @tuExactPct.
  ///
  /// In es, this message translates to:
  /// **'Exactos'**
  String get tuExactPct;

  /// No description provided for @tuNet.
  ///
  /// In es, this message translates to:
  /// **'Neto'**
  String get tuNet;

  /// No description provided for @tuNoPending.
  ///
  /// In es, this message translates to:
  /// **'No hay diferencias por revisar'**
  String get tuNoPending;

  /// No description provided for @tuNoDifferences.
  ///
  /// In es, this message translates to:
  /// **'Sin diferencias en este periodo'**
  String get tuNoDifferences;

  /// No description provided for @tuDay.
  ///
  /// In es, this message translates to:
  /// **'Día'**
  String get tuDay;

  /// No description provided for @auditCashShiftReviewed.
  ///
  /// In es, this message translates to:
  /// **'Diferencia de turno revisada'**
  String get auditCashShiftReviewed;

  /// No description provided for @tuDayDiff.
  ///
  /// In es, this message translates to:
  /// **'{day} · {amount}'**
  String tuDayDiff(String day, String amount);

  /// No description provided for @ordersNewCustomerHint.
  ///
  /// In es, this message translates to:
  /// **'Para apartados, pedidos y saldo a favor.'**
  String get ordersNewCustomerHint;

  /// No description provided for @ordersCustomerNameLabel.
  ///
  /// In es, this message translates to:
  /// **'Nombre *'**
  String get ordersCustomerNameLabel;

  /// No description provided for @ordersCustomerNameHint.
  ///
  /// In es, this message translates to:
  /// **'Nombre o negocio, por ejemplo Fonda Mary'**
  String get ordersCustomerNameHint;

  /// No description provided for @ordersCustomerPhoneLabel.
  ///
  /// In es, this message translates to:
  /// **'Teléfono'**
  String get ordersCustomerPhoneLabel;

  /// No description provided for @ordersCustomerPhoneHint.
  ///
  /// In es, this message translates to:
  /// **'55 1234 5678'**
  String get ordersCustomerPhoneHint;

  /// No description provided for @ordersCustomerRfcLabel.
  ///
  /// In es, this message translates to:
  /// **'RFC (para factura)'**
  String get ordersCustomerRfcLabel;

  /// No description provided for @ordersCustomerRfcHint.
  ///
  /// In es, this message translates to:
  /// **'XAXX010101000'**
  String get ordersCustomerRfcHint;

  /// No description provided for @ordersCustomerNotesLabel.
  ///
  /// In es, this message translates to:
  /// **'Notas'**
  String get ordersCustomerNotesLabel;

  /// No description provided for @ordersCustomerNotesHint.
  ///
  /// In es, this message translates to:
  /// **'Por ejemplo: recoge los sábados, sin azúcar'**
  String get ordersCustomerNotesHint;

  /// No description provided for @ordersPhoneInvalid.
  ///
  /// In es, this message translates to:
  /// **'El teléfono debe tener de 7 a 20 dígitos'**
  String get ordersPhoneInvalid;

  /// No description provided for @ordersRfcInvalid.
  ///
  /// In es, this message translates to:
  /// **'Revisa el RFC: 12 o 13 caracteres, por ejemplo XAXX010101000'**
  String get ordersRfcInvalid;

  /// No description provided for @ordersCreateCustomer.
  ///
  /// In es, this message translates to:
  /// **'Crear cliente'**
  String get ordersCreateCustomer;

  /// No description provided for @loginWhoIsServing.
  ///
  /// In es, this message translates to:
  /// **'¿Quién atiende?'**
  String get loginWhoIsServing;

  /// No description provided for @loginTapNameHint.
  ///
  /// In es, this message translates to:
  /// **'Toca tu nombre y escribe tu PIN'**
  String get loginTapNameHint;

  /// No description provided for @loginPinFor.
  ///
  /// In es, this message translates to:
  /// **'PIN de'**
  String get loginPinFor;

  /// No description provided for @loginRefreshStaff.
  ///
  /// In es, this message translates to:
  /// **'Actualizar personal'**
  String get loginRefreshStaff;

  /// No description provided for @loginFreshBaked.
  ///
  /// In es, this message translates to:
  /// **'Recién horneado: {product}'**
  String loginFreshBaked(String product);

  /// No description provided for @gridFresh.
  ///
  /// In es, this message translates to:
  /// **'Frescos'**
  String get gridFresh;

  /// No description provided for @gridDayOld.
  ///
  /// In es, this message translates to:
  /// **'Día anterior'**
  String get gridDayOld;

  /// No description provided for @gridDayOldBanner.
  ///
  /// In es, this message translates to:
  /// **'Solo productos con piezas del día anterior. El precio ya trae el descuento.'**
  String get gridDayOldBanner;

  /// No description provided for @packTitle.
  ///
  /// In es, this message translates to:
  /// **'Armar bolsas de pan frío'**
  String get packTitle;

  /// No description provided for @packTitleShort.
  ///
  /// In es, this message translates to:
  /// **'Armar bolsas'**
  String get packTitleShort;

  /// No description provided for @invPackSub.
  ///
  /// In es, this message translates to:
  /// **'Pan frío en bolsas de {size}'**
  String invPackSub(int size);

  /// No description provided for @packSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Pan de días anteriores que sobró. Se pueden mezclar panes en una bolsa.'**
  String get packSubtitle;

  /// No description provided for @packAll.
  ///
  /// In es, this message translates to:
  /// **'Poner todo en bolsas'**
  String get packAll;

  /// No description provided for @packLess.
  ///
  /// In es, this message translates to:
  /// **'Una menos'**
  String get packLess;

  /// No description provided for @packMore.
  ///
  /// In es, this message translates to:
  /// **'Una más'**
  String get packMore;

  /// No description provided for @packLeft.
  ///
  /// In es, this message translates to:
  /// **'Hay {count} de días anteriores'**
  String packLeft(int count);

  /// No description provided for @packChosen.
  ///
  /// In es, this message translates to:
  /// **'Piezas elegidas'**
  String get packChosen;

  /// No description provided for @packBags.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 bolsa} other{{count} bolsas}}'**
  String packBags(int count);

  /// No description provided for @packBagOf.
  ///
  /// In es, this message translates to:
  /// **'de {size} piezas · {price} cada una'**
  String packBagOf(int size, String price);

  /// No description provided for @packRest.
  ///
  /// In es, this message translates to:
  /// **'Sobran {rest} piezas. Agrega {missing} más para otra bolsa, o quítalas.'**
  String packRest(int rest, int missing);

  /// No description provided for @packWaste.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 pieza que no va en bolsa se registra como merma (Sin vender).} other{{count} piezas que no van en bolsa se registran como merma (Sin vender).}}'**
  String packWaste(int count);

  /// No description provided for @packWasteManager.
  ///
  /// In es, this message translates to:
  /// **'{count} piezas irían a merma. Más de {limit} necesita al gerente o al dueño.'**
  String packWasteManager(int count, int limit);

  /// No description provided for @packNote.
  ///
  /// In es, this message translates to:
  /// **'Las piezas salen del pan más viejo primero y las bolsas quedan listas para vender en Caja, en la pestaña Pan frío. Funciona sin internet.'**
  String get packNote;

  /// No description provided for @packConfirm.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Armar 1 bolsa} other{Armar {count} bolsas}}'**
  String packConfirm(int count);

  /// No description provided for @packOnlyWaste.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Registrar 1 pieza como merma} other{Registrar {count} piezas como merma}}'**
  String packOnlyWaste(int count);

  /// No description provided for @packNothing.
  ///
  /// In es, this message translates to:
  /// **'No hay pan de días anteriores para poner en bolsas.'**
  String get packNothing;

  /// No description provided for @packDone.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Merma registrada} =1{Se armó 1 bolsa} other{Se armaron {count} bolsas}}'**
  String packDone(int count);

  /// No description provided for @catalogBag.
  ///
  /// In es, this message translates to:
  /// **'Bolsa de pan frío'**
  String get catalogBag;

  /// No description provided for @catalogBagHint.
  ///
  /// In es, this message translates to:
  /// **'Si lo activas, este producto es la bolsa de pan frío: en Caja el pan de días anteriores se vende solo en esta bolsa, y se arma en Producción › Inventario › Armar bolsas.'**
  String get catalogBagHint;

  /// No description provided for @catalogBagOn.
  ///
  /// In es, this message translates to:
  /// **'Este producto es una bolsa de pan frío'**
  String get catalogBagOn;

  /// No description provided for @catalogBagPieces.
  ///
  /// In es, this message translates to:
  /// **'Piezas por bolsa'**
  String get catalogBagPieces;

  /// No description provided for @catalogBagInvalid.
  ///
  /// In es, this message translates to:
  /// **'Las piezas por bolsa van de 2 a 50.'**
  String get catalogBagInvalid;

  /// No description provided for @ltBagHint.
  ///
  /// In es, this message translates to:
  /// **'Bolsa de {size} piezas. En Caja el pan de días anteriores se vende solo en esta bolsa; se arma en Producción › Inventario › Armar bolsas.'**
  String ltBagHint(int size);

  /// No description provided for @stockEventPackOut.
  ///
  /// In es, this message translates to:
  /// **'A bolsa de pan frío'**
  String get stockEventPackOut;

  /// No description provided for @stockEventPackIn.
  ///
  /// In es, this message translates to:
  /// **'Bolsas armadas'**
  String get stockEventPackIn;

  /// No description provided for @gridBags.
  ///
  /// In es, this message translates to:
  /// **'Pan frío'**
  String get gridBags;

  /// No description provided for @gridBagsBanner.
  ///
  /// In es, this message translates to:
  /// **'El pan frío se vende solo en bolsa. Para armar más bolsas: Producción › Inventario › Armar bolsas.'**
  String get gridBagsBanner;

  /// No description provided for @gridBagsLeft.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Queda 1 bolsa} other{Quedan {count} bolsas}}'**
  String gridBagsLeft(int count);

  /// No description provided for @gridDayOldLeft.
  ///
  /// In es, this message translates to:
  /// **'Quedan {count}'**
  String gridDayOldLeft(int count);

  /// No description provided for @saleQtyTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Cuántas piezas de {name}?'**
  String saleQtyTitle(String name);

  /// No description provided for @saleQtyTitleDayOld.
  ///
  /// In es, this message translates to:
  /// **'¿Cuántas piezas de {name} del día anterior?'**
  String saleQtyTitleDayOld(String name);

  /// No description provided for @saleQtyBackspace.
  ///
  /// In es, this message translates to:
  /// **'Borrar último número'**
  String get saleQtyBackspace;

  /// No description provided for @receiptRfc.
  ///
  /// In es, this message translates to:
  /// **'RFC: {rfc}'**
  String receiptRfc(String rfc);

  /// No description provided for @receiptPhone.
  ///
  /// In es, this message translates to:
  /// **'Tel. {phone}'**
  String receiptPhone(String phone);

  /// No description provided for @receiptLineQty.
  ///
  /// In es, this message translates to:
  /// **'{quantity} x {name}'**
  String receiptLineQty(int quantity, String name);

  /// No description provided for @receiptUnitPrice.
  ///
  /// In es, this message translates to:
  /// **'   @ {price} c/u'**
  String receiptUnitPrice(String price);

  /// No description provided for @receiptUnitDayOld.
  ///
  /// In es, this message translates to:
  /// **'   @ {price} c/u · Día anterior (antes {full})'**
  String receiptUnitDayOld(String price, String full);

  /// No description provided for @receiptItems.
  ///
  /// In es, this message translates to:
  /// **'Artículos: {count}'**
  String receiptItems(int count);

  /// No description provided for @receiptCash.
  ///
  /// In es, this message translates to:
  /// **'Efectivo'**
  String get receiptCash;

  /// No description provided for @receiptThanks.
  ///
  /// In es, this message translates to:
  /// **'¡Gracias por su compra!'**
  String get receiptThanks;

  /// No description provided for @receiptPrinting.
  ///
  /// In es, this message translates to:
  /// **'Imprimiendo ticket…'**
  String get receiptPrinting;

  /// No description provided for @receiptPrinted.
  ///
  /// In es, this message translates to:
  /// **'Ticket impreso'**
  String get receiptPrinted;

  /// No description provided for @receiptNoPrinter.
  ///
  /// In es, this message translates to:
  /// **'Sin impresora configurada'**
  String get receiptNoPrinter;

  /// No description provided for @receiptTotalLabel.
  ///
  /// In es, this message translates to:
  /// **'Total {total}'**
  String receiptTotalLabel(String total);

  /// No description provided for @receiptChangeToGive.
  ///
  /// In es, this message translates to:
  /// **'Cambio a entregar'**
  String get receiptChangeToGive;

  /// No description provided for @receiptCashReceived.
  ///
  /// In es, this message translates to:
  /// **'Recibido en efectivo: {amount}'**
  String receiptCashReceived(String amount);

  /// No description provided for @receiptNewSaleIn.
  ///
  /// In es, this message translates to:
  /// **'Nueva venta ({seconds} s)'**
  String receiptNewSaleIn(int seconds);

  /// No description provided for @receiptStay.
  ///
  /// In es, this message translates to:
  /// **'Quedarme en esta pantalla'**
  String get receiptStay;

  /// No description provided for @cashCountBills.
  ///
  /// In es, this message translates to:
  /// **'Billetes'**
  String get cashCountBills;

  /// No description provided for @cashCountCoins.
  ///
  /// In es, this message translates to:
  /// **'Monedas'**
  String get cashCountCoins;

  /// No description provided for @cashCountClear.
  ///
  /// In es, this message translates to:
  /// **'Limpiar'**
  String get cashCountClear;

  /// No description provided for @cashCountByPieces.
  ///
  /// In es, this message translates to:
  /// **'Contar billetes y monedas'**
  String get cashCountByPieces;

  /// No description provided for @cashCountTyped.
  ///
  /// In es, this message translates to:
  /// **'Escribir el total'**
  String get cashCountTyped;

  /// No description provided for @cashTypedLabel.
  ///
  /// In es, this message translates to:
  /// **'Total en el cajón'**
  String get cashTypedLabel;

  /// No description provided for @tuCountTyped.
  ///
  /// In es, this message translates to:
  /// **'Total escrito en la caja, sin desglose de billetes'**
  String get tuCountTyped;

  /// No description provided for @pdTitle.
  ///
  /// In es, this message translates to:
  /// **'Pedidos'**
  String get pdTitle;

  /// No description provided for @pdToday.
  ///
  /// In es, this message translates to:
  /// **'Hoy · {count}'**
  String pdToday(String count);

  /// No description provided for @pdTomorrow.
  ///
  /// In es, this message translates to:
  /// **'Mañana · {count}'**
  String pdTomorrow(String count);

  /// No description provided for @pdLater.
  ///
  /// In es, this message translates to:
  /// **'Próximos · {count}'**
  String pdLater(String count);

  /// No description provided for @pdCustomers.
  ///
  /// In es, this message translates to:
  /// **'Clientes'**
  String get pdCustomers;

  /// No description provided for @pdNew.
  ///
  /// In es, this message translates to:
  /// **'Nuevo pedido'**
  String get pdNew;

  /// No description provided for @pdSearch.
  ///
  /// In es, this message translates to:
  /// **'Cliente, teléfono o producto'**
  String get pdSearch;

  /// No description provided for @pdLate.
  ///
  /// In es, this message translates to:
  /// **'Atrasado'**
  String get pdLate;

  /// No description provided for @pdLateCount.
  ///
  /// In es, this message translates to:
  /// **'Atrasados · {count}'**
  String pdLateCount(String count);

  /// No description provided for @pdPending.
  ///
  /// In es, this message translates to:
  /// **'Por entregar'**
  String get pdPending;

  /// No description provided for @pdPendingCount.
  ///
  /// In es, this message translates to:
  /// **'Por entregar · {count}'**
  String pdPendingCount(String count);

  /// No description provided for @pdDone.
  ///
  /// In es, this message translates to:
  /// **'Entregado'**
  String get pdDone;

  /// No description provided for @pdDoneCount.
  ///
  /// In es, this message translates to:
  /// **'Entregados · {count}'**
  String pdDoneCount(String count);

  /// No description provided for @pdNothing.
  ///
  /// In es, this message translates to:
  /// **'No hay pedidos para este día'**
  String get pdNothing;

  /// No description provided for @pdNoMatch.
  ///
  /// In es, this message translates to:
  /// **'Ningún pedido coincide con la búsqueda'**
  String get pdNoMatch;

  /// No description provided for @pdPickOne.
  ///
  /// In es, this message translates to:
  /// **'Toca un pedido para ver el detalle'**
  String get pdPickOne;

  /// No description provided for @pdDayTime.
  ///
  /// In es, this message translates to:
  /// **'{day} · {time}'**
  String pdDayTime(String day, String time);

  /// No description provided for @pdDayToday.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get pdDayToday;

  /// No description provided for @pdDayTomorrow.
  ///
  /// In es, this message translates to:
  /// **'Mañana'**
  String get pdDayTomorrow;

  /// No description provided for @pdDayYesterday.
  ///
  /// In es, this message translates to:
  /// **'Ayer'**
  String get pdDayYesterday;

  /// No description provided for @pdBalanceFavor.
  ///
  /// In es, this message translates to:
  /// **'Saldo a favor'**
  String get pdBalanceFavor;

  /// No description provided for @pdToCollect.
  ///
  /// In es, this message translates to:
  /// **'Por cobrar'**
  String get pdToCollect;

  /// No description provided for @pdTotal.
  ///
  /// In es, this message translates to:
  /// **'Total'**
  String get pdTotal;

  /// No description provided for @pdPaid.
  ///
  /// In es, this message translates to:
  /// **'Pagado'**
  String get pdPaid;

  /// No description provided for @pdOwes.
  ///
  /// In es, this message translates to:
  /// **'Debe {amount}'**
  String pdOwes(String amount);

  /// No description provided for @pdFavor.
  ///
  /// In es, this message translates to:
  /// **'Saldo a favor {amount}'**
  String pdFavor(String amount);

  /// No description provided for @pdHandOver.
  ///
  /// In es, this message translates to:
  /// **'Entregar'**
  String get pdHandOver;

  /// No description provided for @pdCollectAndHandOver.
  ///
  /// In es, this message translates to:
  /// **'Cobrar {amount} y entregar'**
  String pdCollectAndHandOver(String amount);

  /// No description provided for @pdEditOrder.
  ///
  /// In es, this message translates to:
  /// **'Editar pedido'**
  String get pdEditOrder;

  /// No description provided for @pdEditCustomer.
  ///
  /// In es, this message translates to:
  /// **'Editar'**
  String get pdEditCustomer;

  /// No description provided for @pdNote.
  ///
  /// In es, this message translates to:
  /// **'Nota: {note}'**
  String pdNote(String note);

  /// No description provided for @pdOnce.
  ///
  /// In es, this message translates to:
  /// **'Una vez'**
  String get pdOnce;

  /// No description provided for @pdWeekly.
  ///
  /// In es, this message translates to:
  /// **'Cada semana · {days}'**
  String pdWeekly(String days);

  /// No description provided for @pdWho.
  ///
  /// In es, this message translates to:
  /// **'¿Para quién es el pedido?'**
  String get pdWho;

  /// No description provided for @pdNewCustomerNamed.
  ///
  /// In es, this message translates to:
  /// **'Cliente nuevo “{name}”'**
  String pdNewCustomerNamed(String name);

  /// No description provided for @pdWhoHint.
  ///
  /// In es, this message translates to:
  /// **'Busca por nombre o teléfono; no importan los acentos. Así no se crea el mismo cliente dos veces.'**
  String get pdWhoHint;

  /// No description provided for @pdTypeToSearch.
  ///
  /// In es, this message translates to:
  /// **'Escribe al menos 2 letras'**
  String get pdTypeToSearch;

  /// No description provided for @pdCustomerActions.
  ///
  /// In es, this message translates to:
  /// **'¿Qué hacemos con {name}?'**
  String pdCustomerActions(String name);

  /// No description provided for @pdEditCustomerTitle.
  ///
  /// In es, this message translates to:
  /// **'Editar cliente'**
  String get pdEditCustomerTitle;

  /// No description provided for @pdSaveChanges.
  ///
  /// In es, this message translates to:
  /// **'Guardar cambios'**
  String get pdSaveChanges;

  /// No description provided for @pdWasNamed.
  ///
  /// In es, this message translates to:
  /// **'Antes: “{name}”. Se corrige en sus pedidos y comprobantes nuevos.'**
  String pdWasNamed(String name);

  /// No description provided for @pdEditAudit.
  ///
  /// In es, this message translates to:
  /// **'Queda en Auditoría quién lo cambió. El saldo y el historial no cambian.'**
  String get pdEditAudit;

  /// No description provided for @pdStep1.
  ///
  /// In es, this message translates to:
  /// **'Paso 1 de 2 · Productos'**
  String get pdStep1;

  /// No description provided for @pdStep2.
  ///
  /// In es, this message translates to:
  /// **'Paso 2 de 2 · Cuándo y anticipo'**
  String get pdStep2;

  /// No description provided for @pdEditing.
  ///
  /// In es, this message translates to:
  /// **'Editar pedido'**
  String get pdEditing;

  /// No description provided for @pdNoChargeNow.
  ///
  /// In es, this message translates to:
  /// **'No se cobra ahora; solo el anticipo, si lo hay'**
  String get pdNoChargeNow;

  /// No description provided for @pdCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get pdCancel;

  /// No description provided for @pdBack.
  ///
  /// In es, this message translates to:
  /// **'Productos'**
  String get pdBack;

  /// No description provided for @pdCustomer.
  ///
  /// In es, this message translates to:
  /// **'Cliente'**
  String get pdCustomer;

  /// No description provided for @pdChange.
  ///
  /// In es, this message translates to:
  /// **'Cambiar'**
  String get pdChange;

  /// No description provided for @pdPieces.
  ///
  /// In es, this message translates to:
  /// **'Pedido · {count} piezas'**
  String pdPieces(String count);

  /// No description provided for @pdEmptyOrder.
  ///
  /// In es, this message translates to:
  /// **'Toca los productos para agregarlos al pedido'**
  String get pdEmptyOrder;

  /// No description provided for @pdAddNote.
  ///
  /// In es, this message translates to:
  /// **'Nota para el pedido (dedicatoria, sin azúcar…)'**
  String get pdAddNote;

  /// No description provided for @pdNext.
  ///
  /// In es, this message translates to:
  /// **'Siguiente: fecha y hora'**
  String get pdNext;

  /// No description provided for @pdRepeats.
  ///
  /// In es, this message translates to:
  /// **'Se repite'**
  String get pdRepeats;

  /// No description provided for @pdDay.
  ///
  /// In es, this message translates to:
  /// **'Día'**
  String get pdDay;

  /// No description provided for @pdWeekdays.
  ///
  /// In es, this message translates to:
  /// **'Días'**
  String get pdWeekdays;

  /// No description provided for @pdStartsDay.
  ///
  /// In es, this message translates to:
  /// **'Empieza'**
  String get pdStartsDay;

  /// No description provided for @pdTime.
  ///
  /// In es, this message translates to:
  /// **'Hora de recoger'**
  String get pdTime;

  /// No description provided for @pdOtherTime.
  ///
  /// In es, this message translates to:
  /// **'Otra hora…'**
  String get pdOtherTime;

  /// No description provided for @pdOtherDate.
  ///
  /// In es, this message translates to:
  /// **'Otra fecha'**
  String get pdOtherDate;

  /// No description provided for @pdAdvance.
  ///
  /// In es, this message translates to:
  /// **'Anticipo'**
  String get pdAdvance;

  /// No description provided for @pdNoAdvance.
  ///
  /// In es, this message translates to:
  /// **'Sin anticipo'**
  String get pdNoAdvance;

  /// No description provided for @pdHalf.
  ///
  /// In es, this message translates to:
  /// **'50% · {amount}'**
  String pdHalf(String amount);

  /// No description provided for @pdAll.
  ///
  /// In es, this message translates to:
  /// **'Todo · {amount}'**
  String pdAll(String amount);

  /// No description provided for @pdOther.
  ///
  /// In es, this message translates to:
  /// **'Otro'**
  String get pdOther;

  /// No description provided for @pdAdvanceHint.
  ///
  /// In es, this message translates to:
  /// **'± \$10 por toque, o escribe la cantidad'**
  String get pdAdvanceHint;

  /// No description provided for @pdMissed.
  ///
  /// In es, this message translates to:
  /// **'Si no viene'**
  String get pdMissed;

  /// No description provided for @pdMissedCharge.
  ///
  /// In es, this message translates to:
  /// **'Se cobra del saldo'**
  String get pdMissedCharge;

  /// No description provided for @pdMissedFree.
  ///
  /// In es, this message translates to:
  /// **'No se cobra'**
  String get pdMissedFree;

  /// No description provided for @pdSummary.
  ///
  /// In es, this message translates to:
  /// **'Resumen'**
  String get pdSummary;

  /// No description provided for @pdAdvanceToday.
  ///
  /// In es, this message translates to:
  /// **'Anticipo hoy'**
  String get pdAdvanceToday;

  /// No description provided for @pdPayOnPickup.
  ///
  /// In es, this message translates to:
  /// **'Paga al recoger'**
  String get pdPayOnPickup;

  /// No description provided for @pdSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar pedido'**
  String get pdSave;

  /// No description provided for @pdSaveAndCharge.
  ///
  /// In es, this message translates to:
  /// **'Guardar pedido y cobrar {amount}'**
  String pdSaveAndCharge(String amount);

  /// No description provided for @pdSaveChangesOrder.
  ///
  /// In es, this message translates to:
  /// **'Guardar cambios del pedido'**
  String get pdSaveChangesOrder;

  /// No description provided for @pdSlipHint.
  ///
  /// In es, this message translates to:
  /// **'Imprime el comprobante y abre el cajón.'**
  String get pdSlipHint;

  /// No description provided for @pdNeedsServer.
  ///
  /// In es, this message translates to:
  /// **'Se necesita conexión con el servidor para guardar el pedido'**
  String get pdNeedsServer;

  /// No description provided for @pdSaveFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar el pedido. Intenta de nuevo.'**
  String get pdSaveFailed;

  /// No description provided for @pdSaved.
  ///
  /// In es, this message translates to:
  /// **'Pedido guardado para {when}'**
  String pdSaved(String when);

  /// No description provided for @pdIncomplete.
  ///
  /// In es, this message translates to:
  /// **'Elige al menos un producto, el día y la hora'**
  String get pdIncomplete;

  /// No description provided for @pdClockTitle.
  ///
  /// In es, this message translates to:
  /// **'Hora de recoger'**
  String get pdClockTitle;

  /// No description provided for @pdHour.
  ///
  /// In es, this message translates to:
  /// **'Hora'**
  String get pdHour;

  /// No description provided for @pdMinute.
  ///
  /// In es, this message translates to:
  /// **'Minutos'**
  String get pdMinute;

  /// No description provided for @pdAccept.
  ///
  /// In es, this message translates to:
  /// **'Aceptar'**
  String get pdAccept;

  /// No description provided for @pdWhenOnce.
  ///
  /// In es, this message translates to:
  /// **'{day} · {time}'**
  String pdWhenOnce(String day, String time);

  /// No description provided for @pdWhenWeekly.
  ///
  /// In es, this message translates to:
  /// **'{days} · {time}'**
  String pdWhenWeekly(String days, String time);

  /// Short weekday names, Monday first, comma separated (M25 day buttons).
  ///
  /// In es, this message translates to:
  /// **'lun,mar,mié,jue,vie,sáb,dom'**
  String get pdWeekdayShort;

  /// No description provided for @ocTitle.
  ///
  /// In es, this message translates to:
  /// **'Cambiar pedido'**
  String get ocTitle;

  /// No description provided for @ocWhat.
  ///
  /// In es, this message translates to:
  /// **'¿Qué quieres hacer?'**
  String get ocWhat;

  /// No description provided for @ocIsPaused.
  ///
  /// In es, this message translates to:
  /// **'En pausa'**
  String get ocIsPaused;

  /// No description provided for @ocEdit.
  ///
  /// In es, this message translates to:
  /// **'Cambiar piezas u horario'**
  String get ocEdit;

  /// No description provided for @ocEditSub.
  ///
  /// In es, this message translates to:
  /// **'Productos, días y hora, desde una fecha.'**
  String get ocEditSub;

  /// No description provided for @ocEditSubOnce.
  ///
  /// In es, this message translates to:
  /// **'Productos, día y hora.'**
  String get ocEditSubOnce;

  /// No description provided for @ocEditTitle.
  ///
  /// In es, this message translates to:
  /// **'Lo que lleva ahora'**
  String get ocEditTitle;

  /// No description provided for @ocEditHintStanding.
  ///
  /// In es, this message translates to:
  /// **'Abre el pedido para cambiarlo. Eliges desde qué día aplica; los pedidos de días anteriores no cambian.'**
  String get ocEditHintStanding;

  /// No description provided for @ocEditHintOnce.
  ///
  /// In es, this message translates to:
  /// **'Abre el pedido para cambiar productos, día u hora.'**
  String get ocEditHintOnce;

  /// No description provided for @ocEditOpen.
  ///
  /// In es, this message translates to:
  /// **'Abrir para cambiar'**
  String get ocEditOpen;

  /// No description provided for @ocSkip.
  ///
  /// In es, this message translates to:
  /// **'Saltar un día'**
  String get ocSkip;

  /// No description provided for @ocSkipSub.
  ///
  /// In es, this message translates to:
  /// **'“Ese día no vengo”. No se cobra.'**
  String get ocSkipSub;

  /// No description provided for @ocSkipTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Qué días no viene?'**
  String get ocSkipTitle;

  /// No description provided for @ocSkipHint.
  ///
  /// In es, this message translates to:
  /// **'Toca los días que se saltan. Toca otra vez para que vuelva.'**
  String get ocSkipHint;

  /// No description provided for @ocSkipNoCharge.
  ///
  /// In es, this message translates to:
  /// **'Esos días no se hace el pedido ni se cobra.'**
  String get ocSkipNoCharge;

  /// No description provided for @ocSkipSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar días'**
  String get ocSkipSave;

  /// No description provided for @ocPickDays.
  ///
  /// In es, this message translates to:
  /// **'Elige al menos un día.'**
  String get ocPickDays;

  /// No description provided for @ocPause.
  ///
  /// In es, this message translates to:
  /// **'Pausar'**
  String get ocPause;

  /// No description provided for @ocPauseSub.
  ///
  /// In es, this message translates to:
  /// **'Vacaciones: del … al …, y vuelve solo.'**
  String get ocPauseSub;

  /// No description provided for @ocPauseTitle.
  ///
  /// In es, this message translates to:
  /// **'Pausar el pedido'**
  String get ocPauseTitle;

  /// No description provided for @ocPauseFrom.
  ///
  /// In es, this message translates to:
  /// **'Desde'**
  String get ocPauseFrom;

  /// No description provided for @ocPauseUntil.
  ///
  /// In es, this message translates to:
  /// **'Hasta'**
  String get ocPauseUntil;

  /// No description provided for @ocPauseOpen.
  ///
  /// In es, this message translates to:
  /// **'Hasta que avise'**
  String get ocPauseOpen;

  /// No description provided for @ocPauseSummary.
  ///
  /// In es, this message translates to:
  /// **'No se hace desde el {from}. Vuelve solo el {back}.'**
  String ocPauseSummary(String from, String back);

  /// No description provided for @ocPauseSummaryOpen.
  ///
  /// In es, this message translates to:
  /// **'No se hace desde el {from} hasta que lo reanuden.'**
  String ocPauseSummaryOpen(String from);

  /// No description provided for @ocPauseSave.
  ///
  /// In es, this message translates to:
  /// **'Pausar pedido'**
  String get ocPauseSave;

  /// No description provided for @ocPausedTitle.
  ///
  /// In es, this message translates to:
  /// **'Este pedido está en pausa'**
  String get ocPausedTitle;

  /// No description provided for @ocPausedOpen.
  ///
  /// In es, this message translates to:
  /// **'En pausa desde el {from}, sin fecha de regreso.'**
  String ocPausedOpen(String from);

  /// No description provided for @ocPausedRange.
  ///
  /// In es, this message translates to:
  /// **'En pausa del {from} al {until}.'**
  String ocPausedRange(String from, String until);

  /// No description provided for @ocResume.
  ///
  /// In es, this message translates to:
  /// **'Reanudar pedido'**
  String get ocResume;

  /// No description provided for @ocCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar pedido'**
  String get ocCancel;

  /// No description provided for @ocCancelSub.
  ///
  /// In es, this message translates to:
  /// **'Termina para siempre. Queda en auditoría.'**
  String get ocCancelSub;

  /// No description provided for @ocCancelTitle.
  ///
  /// In es, this message translates to:
  /// **'Cancelar el pedido'**
  String get ocCancelTitle;

  /// No description provided for @ocCancelHint.
  ///
  /// In es, this message translates to:
  /// **'Ya no se harán más pedidos. Los ya entregados no cambian.'**
  String get ocCancelHint;

  /// No description provided for @ocReasonNoLonger.
  ///
  /// In es, this message translates to:
  /// **'Ya no lo necesita'**
  String get ocReasonNoLonger;

  /// No description provided for @ocReasonClosed.
  ///
  /// In es, this message translates to:
  /// **'Cerró el negocio'**
  String get ocReasonClosed;

  /// No description provided for @ocReasonMistake.
  ///
  /// In es, this message translates to:
  /// **'Se capturó mal'**
  String get ocReasonMistake;

  /// No description provided for @ocReasonOther.
  ///
  /// In es, this message translates to:
  /// **'Otro motivo'**
  String get ocReasonOther;

  /// No description provided for @ocReasonHint.
  ///
  /// In es, this message translates to:
  /// **'Detalle (opcional; obligatorio en “Otro motivo”)'**
  String get ocReasonHint;

  /// No description provided for @ocReasonNeeded.
  ///
  /// In es, this message translates to:
  /// **'Elige el motivo de la cancelación.'**
  String get ocReasonNeeded;

  /// No description provided for @ocCancelBalance.
  ///
  /// In es, this message translates to:
  /// **'El cliente tiene {amount} a favor. Ese saldo se queda para sus siguientes compras o pedidos.'**
  String ocCancelBalance(String amount);

  /// No description provided for @ocCancelSave.
  ///
  /// In es, this message translates to:
  /// **'Cancelar pedido'**
  String get ocCancelSave;

  /// No description provided for @pdApplyFrom.
  ///
  /// In es, this message translates to:
  /// **'A partir de'**
  String get pdApplyFrom;

  /// No description provided for @pdApplyHint.
  ///
  /// In es, this message translates to:
  /// **'Los pedidos antes de ese día se quedan como estaban.'**
  String get pdApplyHint;

  /// No description provided for @navHistory.
  ///
  /// In es, this message translates to:
  /// **'Historial'**
  String get navHistory;

  /// No description provided for @hiTitle.
  ///
  /// In es, this message translates to:
  /// **'Historial de ventas'**
  String get hiTitle;

  /// No description provided for @hiScopeShift.
  ///
  /// In es, this message translates to:
  /// **'Mis ventas de este turno'**
  String get hiScopeShift;

  /// No description provided for @hiScopeBranch.
  ///
  /// In es, this message translates to:
  /// **'Toda la sucursal'**
  String get hiScopeBranch;

  /// No description provided for @hiThisBranch.
  ///
  /// In es, this message translates to:
  /// **'Esta sucursal'**
  String get hiThisBranch;

  /// No description provided for @hiRefresh.
  ///
  /// In es, this message translates to:
  /// **'Actualizar'**
  String get hiRefresh;

  /// No description provided for @hiToday.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get hiToday;

  /// No description provided for @hiYesterday.
  ///
  /// In es, this message translates to:
  /// **'Ayer'**
  String get hiYesterday;

  /// No description provided for @hiWeek.
  ///
  /// In es, this message translates to:
  /// **'7 días'**
  String get hiWeek;

  /// No description provided for @hiSearch.
  ///
  /// In es, this message translates to:
  /// **'Folio, producto, cajero o total'**
  String get hiSearch;

  /// No description provided for @hiAllCashiers.
  ///
  /// In es, this message translates to:
  /// **'Todos los cajeros'**
  String get hiAllCashiers;

  /// No description provided for @hiWithRefund.
  ///
  /// In es, this message translates to:
  /// **'Con devolución'**
  String get hiWithRefund;

  /// No description provided for @hiVoided.
  ///
  /// In es, this message translates to:
  /// **'Canceladas'**
  String get hiVoided;

  /// No description provided for @hiPrepaid.
  ///
  /// In es, this message translates to:
  /// **'Pagadas con saldo'**
  String get hiPrepaid;

  /// No description provided for @hiOffline.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión: solo se ven las ventas de esta caja.'**
  String get hiOffline;

  /// No description provided for @hiSold.
  ///
  /// In es, this message translates to:
  /// **'Vendido'**
  String get hiSold;

  /// No description provided for @hiTickets.
  ///
  /// In es, this message translates to:
  /// **'Tickets'**
  String get hiTickets;

  /// No description provided for @hiAverage.
  ///
  /// In es, this message translates to:
  /// **'Ticket promedio'**
  String get hiAverage;

  /// No description provided for @hiReturned.
  ///
  /// In es, this message translates to:
  /// **'Devuelto'**
  String get hiReturned;

  /// No description provided for @hiNoShift.
  ///
  /// In es, this message translates to:
  /// **'No hay turno abierto. Abre la caja para ver tus ventas.'**
  String get hiNoShift;

  /// No description provided for @hiEmpty.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay ventas.'**
  String get hiEmpty;

  /// No description provided for @hiPick.
  ///
  /// In es, this message translates to:
  /// **'Elige un ticket para ver el detalle.'**
  String get hiPick;

  /// No description provided for @hiStatusPaid.
  ///
  /// In es, this message translates to:
  /// **'Pagada'**
  String get hiStatusPaid;

  /// No description provided for @hiStatusVoided.
  ///
  /// In es, this message translates to:
  /// **'Cancelada'**
  String get hiStatusVoided;

  /// No description provided for @hiStatusRefunded.
  ///
  /// In es, this message translates to:
  /// **'Devuelta'**
  String get hiStatusRefunded;

  /// No description provided for @hiStatusPartial.
  ///
  /// In es, this message translates to:
  /// **'Devuelta parcial'**
  String get hiStatusPartial;

  /// No description provided for @hiColTime.
  ///
  /// In es, this message translates to:
  /// **'Hora'**
  String get hiColTime;

  /// No description provided for @hiColFolio.
  ///
  /// In es, this message translates to:
  /// **'Folio'**
  String get hiColFolio;

  /// No description provided for @hiColCashier.
  ///
  /// In es, this message translates to:
  /// **'Cajero'**
  String get hiColCashier;

  /// No description provided for @hiColProducts.
  ///
  /// In es, this message translates to:
  /// **'Productos'**
  String get hiColProducts;

  /// No description provided for @hiColTotal.
  ///
  /// In es, this message translates to:
  /// **'Total'**
  String get hiColTotal;

  /// No description provided for @hiColState.
  ///
  /// In es, this message translates to:
  /// **'Estado'**
  String get hiColState;

  /// No description provided for @hiItems.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 producto} other{{count} productos}}'**
  String hiItems(int count);

  /// No description provided for @hiWhenWho.
  ///
  /// In es, this message translates to:
  /// **'{when} · {cashier}'**
  String hiWhenWho(String when, String cashier);

  /// No description provided for @hiDetailFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir el detalle. Revisa la conexión.'**
  String get hiDetailFailed;

  /// No description provided for @hiLineReturned.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 devuelta} other{{count} devueltas}}'**
  String hiLineReturned(int count);

  /// No description provided for @hiDiscount.
  ///
  /// In es, this message translates to:
  /// **'Descuento'**
  String get hiDiscount;

  /// No description provided for @hiPaidWith.
  ///
  /// In es, this message translates to:
  /// **'Pago'**
  String get hiPaidWith;

  /// No description provided for @hiCashGiven.
  ///
  /// In es, this message translates to:
  /// **'Efectivo'**
  String get hiCashGiven;

  /// No description provided for @hiCashChange.
  ///
  /// In es, this message translates to:
  /// **'{given} · cambio {change}'**
  String hiCashChange(String given, String change);

  /// No description provided for @hiRefunded.
  ///
  /// In es, this message translates to:
  /// **'Devuelto'**
  String get hiRefunded;

  /// No description provided for @hiReprint.
  ///
  /// In es, this message translates to:
  /// **'Reimprimir ticket'**
  String get hiReprint;

  /// No description provided for @hiRefund.
  ///
  /// In es, this message translates to:
  /// **'Devolver'**
  String get hiRefund;

  /// No description provided for @hiRefundHint.
  ///
  /// In es, this message translates to:
  /// **'Devolver pide la aprobación del gerente si no tienes el permiso.'**
  String get hiRefundHint;

  /// No description provided for @hiReprinted.
  ///
  /// In es, this message translates to:
  /// **'Ticket reimpreso.'**
  String get hiReprinted;

  /// No description provided for @hiPrintFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo imprimir. Revisa la impresora.'**
  String get hiPrintFailed;

  /// No description provided for @hiCopy.
  ///
  /// In es, this message translates to:
  /// **'*** COPIA ***'**
  String get hiCopy;

  /// No description provided for @hiReprintedAt.
  ///
  /// In es, this message translates to:
  /// **'Reimpreso {at}'**
  String hiReprintedAt(String at);

  /// No description provided for @invViewCards.
  ///
  /// In es, this message translates to:
  /// **'Tarjetas'**
  String get invViewCards;

  /// No description provided for @invViewTable.
  ///
  /// In es, this message translates to:
  /// **'Tabla'**
  String get invViewTable;

  /// No description provided for @invDayOldShort.
  ///
  /// In es, this message translates to:
  /// **'Día ant.'**
  String get invDayOldShort;

  /// No description provided for @invColProduct.
  ///
  /// In es, this message translates to:
  /// **'Producto'**
  String get invColProduct;

  /// No description provided for @invColCategory.
  ///
  /// In es, this message translates to:
  /// **'Categoría'**
  String get invColCategory;

  /// No description provided for @invColTotal.
  ///
  /// In es, this message translates to:
  /// **'Total'**
  String get invColTotal;

  /// No description provided for @invColDue.
  ///
  /// In es, this message translates to:
  /// **'Para merma'**
  String get invColDue;

  /// No description provided for @invColState.
  ///
  /// In es, this message translates to:
  /// **'Estado'**
  String get invColState;

  /// No description provided for @invFreshSub.
  ///
  /// In es, this message translates to:
  /// **'a precio normal'**
  String get invFreshSub;

  /// No description provided for @invLots.
  ///
  /// In es, this message translates to:
  /// **'Lotes'**
  String get invLots;

  /// No description provided for @invNoLots.
  ///
  /// In es, this message translates to:
  /// **'No hay lotes de este producto.'**
  String get invNoLots;

  /// No description provided for @invLotBaked.
  ///
  /// In es, this message translates to:
  /// **'Horneado'**
  String get invLotBaked;

  /// No description provided for @invLotLeft.
  ///
  /// In es, this message translates to:
  /// **'Quedan'**
  String get invLotLeft;

  /// No description provided for @invLotSold.
  ///
  /// In es, this message translates to:
  /// **'Vendido'**
  String get invLotSold;

  /// No description provided for @invLotDue.
  ///
  /// In es, this message translates to:
  /// **'Para merma'**
  String get invLotDue;

  /// No description provided for @invShort.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 pieza vendida sin lote registrado} other{{count} piezas vendidas sin lote registrado}}'**
  String invShort(int count);

  /// No description provided for @ltSetupTitle.
  ///
  /// In es, this message translates to:
  /// **'Usar sin servidor'**
  String get ltSetupTitle;

  /// No description provided for @ltBusinessSub.
  ///
  /// In es, this message translates to:
  /// **'Los datos del negocio que salen en el ticket. Puedes cambiarlos después.'**
  String get ltBusinessSub;

  /// No description provided for @ltOwnerSub.
  ///
  /// In es, this message translates to:
  /// **'El dueño entra con este PIN y da de alta a los demás.'**
  String get ltOwnerSub;

  /// No description provided for @ltStepOf.
  ///
  /// In es, this message translates to:
  /// **'Paso {step} de {total}'**
  String ltStepOf(int step, int total);

  /// No description provided for @ltTradeName.
  ///
  /// In es, this message translates to:
  /// **'Nombre del negocio'**
  String get ltTradeName;

  /// No description provided for @ltTradeNameHint.
  ///
  /// In es, this message translates to:
  /// **'Panadería …'**
  String get ltTradeNameHint;

  /// No description provided for @ltBranchName.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la sucursal'**
  String get ltBranchName;

  /// No description provided for @ltBranchNameHint.
  ///
  /// In es, this message translates to:
  /// **'Centro'**
  String get ltBranchNameHint;

  /// No description provided for @ltAddress.
  ///
  /// In es, this message translates to:
  /// **'Dirección (opcional)'**
  String get ltAddress;

  /// No description provided for @ltPhone.
  ///
  /// In es, this message translates to:
  /// **'Teléfono (opcional)'**
  String get ltPhone;

  /// No description provided for @ltFooter.
  ///
  /// In es, this message translates to:
  /// **'Mensaje al pie del ticket (opcional)'**
  String get ltFooter;

  /// No description provided for @ltOwnerName.
  ///
  /// In es, this message translates to:
  /// **'Nombre del dueño'**
  String get ltOwnerName;

  /// No description provided for @ltPin.
  ///
  /// In es, this message translates to:
  /// **'PIN (4 a 6 números)'**
  String get ltPin;

  /// No description provided for @ltPinAgain.
  ///
  /// In es, this message translates to:
  /// **'Repite el PIN'**
  String get ltPinAgain;

  /// No description provided for @ltPinRule.
  ///
  /// In es, this message translates to:
  /// **'El PIN es de 4 a 6 números.'**
  String get ltPinRule;

  /// No description provided for @ltPinMismatch.
  ///
  /// In es, this message translates to:
  /// **'Los PIN no coinciden.'**
  String get ltPinMismatch;

  /// No description provided for @ltOwnerHint.
  ///
  /// In es, this message translates to:
  /// **'Guarda bien este PIN: sin servidor no hay forma de recuperarlo desde otro lugar.'**
  String get ltOwnerHint;

  /// No description provided for @ltRequired.
  ///
  /// In es, this message translates to:
  /// **'Obligatorio'**
  String get ltRequired;

  /// No description provided for @ltNext.
  ///
  /// In es, this message translates to:
  /// **'Siguiente'**
  String get ltNext;

  /// No description provided for @ltFinish.
  ///
  /// In es, this message translates to:
  /// **'Empezar a vender'**
  String get ltFinish;

  /// No description provided for @ltBack.
  ///
  /// In es, this message translates to:
  /// **'Atrás'**
  String get ltBack;

  /// No description provided for @ltUseServer.
  ///
  /// In es, this message translates to:
  /// **'Tengo servidor'**
  String get ltUseServer;

  /// No description provided for @ltSetupFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar. Intenta otra vez.'**
  String get ltSetupFailed;

  /// No description provided for @ltNoServerOption.
  ///
  /// In es, this message translates to:
  /// **'¿Sin servidor? Usar solo en esta tableta'**
  String get ltNoServerOption;

  /// No description provided for @ltNoServerOptionSub.
  ///
  /// In es, this message translates to:
  /// **'Edición Light: una tableta, los datos se guardan aquí.'**
  String get ltNoServerOptionSub;

  /// No description provided for @navAdmin.
  ///
  /// In es, this message translates to:
  /// **'Administrar'**
  String get navAdmin;

  /// No description provided for @ltPill.
  ///
  /// In es, this message translates to:
  /// **'Light · en esta tableta'**
  String get ltPill;

  /// No description provided for @ltTabStaff.
  ///
  /// In es, this message translates to:
  /// **'Empleados'**
  String get ltTabStaff;

  /// No description provided for @ltTabBusiness.
  ///
  /// In es, this message translates to:
  /// **'Negocio'**
  String get ltTabBusiness;

  /// No description provided for @rpMonth.
  ///
  /// In es, this message translates to:
  /// **'Mes'**
  String get rpMonth;

  /// No description provided for @rpSold.
  ///
  /// In es, this message translates to:
  /// **'Vendido'**
  String get rpSold;

  /// No description provided for @rpDiscounts.
  ///
  /// In es, this message translates to:
  /// **'Descuentos {amount}'**
  String rpDiscounts(String amount);

  /// No description provided for @rpVoided.
  ///
  /// In es, this message translates to:
  /// **'Canceladas'**
  String get rpVoided;

  /// No description provided for @rpByProduct.
  ///
  /// In es, this message translates to:
  /// **'Por producto'**
  String get rpByProduct;

  /// No description provided for @rpByCashier.
  ///
  /// In es, this message translates to:
  /// **'Por cajero'**
  String get rpByCashier;

  /// No description provided for @rpByHour.
  ///
  /// In es, this message translates to:
  /// **'Por hora'**
  String get rpByHour;

  /// No description provided for @rpShifts.
  ///
  /// In es, this message translates to:
  /// **'Cortes de caja'**
  String get rpShifts;

  /// No description provided for @rpNoSales.
  ///
  /// In es, this message translates to:
  /// **'No hay ventas en estas fechas.'**
  String get rpNoSales;

  /// No description provided for @rpNoShifts.
  ///
  /// In es, this message translates to:
  /// **'No se cerró ningún turno en estas fechas.'**
  String get rpNoShifts;

  /// No description provided for @rpPieces.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 pza} other{{count} pzas}}'**
  String rpPieces(int count);

  /// No description provided for @rpHour.
  ///
  /// In es, this message translates to:
  /// **'{hour}:00'**
  String rpHour(String hour);

  /// No description provided for @rpShiftZ.
  ///
  /// In es, this message translates to:
  /// **'Corte Z {number}'**
  String rpShiftZ(int number);

  /// No description provided for @rpShiftNoZ.
  ///
  /// In es, this message translates to:
  /// **'Corte'**
  String get rpShiftNoZ;

  /// No description provided for @rpExact.
  ///
  /// In es, this message translates to:
  /// **'Cuadró'**
  String get rpExact;

  /// No description provided for @rpVariance.
  ///
  /// In es, this message translates to:
  /// **'Diferencia {amount}'**
  String rpVariance(String amount);

  /// No description provided for @ltRoleOwner.
  ///
  /// In es, this message translates to:
  /// **'Dueño'**
  String get ltRoleOwner;

  /// No description provided for @ltRoleManager.
  ///
  /// In es, this message translates to:
  /// **'Gerente'**
  String get ltRoleManager;

  /// No description provided for @ltRoleCashier.
  ///
  /// In es, this message translates to:
  /// **'Cajero'**
  String get ltRoleCashier;

  /// No description provided for @ltRoleBaker.
  ///
  /// In es, this message translates to:
  /// **'Panadero'**
  String get ltRoleBaker;

  /// No description provided for @ltRoleOwnerHint.
  ///
  /// In es, this message translates to:
  /// **'Todo: ventas, caja, empleados, productos y reportes'**
  String get ltRoleOwnerHint;

  /// No description provided for @ltRoleManagerHint.
  ///
  /// In es, this message translates to:
  /// **'Ventas, caja, devoluciones, descuentos y reportes'**
  String get ltRoleManagerHint;

  /// No description provided for @ltRoleCashierHint.
  ///
  /// In es, this message translates to:
  /// **'Vende y abre o cierra su turno'**
  String get ltRoleCashierHint;

  /// No description provided for @ltStaffHint.
  ///
  /// In es, this message translates to:
  /// **'Quien trabaja en esta tableta. Cada quien entra con su propio PIN.'**
  String get ltStaffHint;

  /// No description provided for @ltStaffAdd.
  ///
  /// In es, this message translates to:
  /// **'Agregar empleado'**
  String get ltStaffAdd;

  /// No description provided for @ltStaffEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar empleado'**
  String get ltStaffEdit;

  /// No description provided for @ltStaffCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 persona} other{{count} personas}}'**
  String ltStaffCount(int count);

  /// No description provided for @ltStaffYou.
  ///
  /// In es, this message translates to:
  /// **'{name} (tú)'**
  String ltStaffYou(String name);

  /// No description provided for @ltStaffName.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get ltStaffName;

  /// No description provided for @ltStaffRole.
  ///
  /// In es, this message translates to:
  /// **'Puesto'**
  String get ltStaffRole;

  /// No description provided for @ltStaffChangePin.
  ///
  /// In es, this message translates to:
  /// **'Cambiar PIN'**
  String get ltStaffChangePin;

  /// No description provided for @ltStaffRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar'**
  String get ltStaffRemove;

  /// No description provided for @ltStaffRemoveTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Quitar a {name}?'**
  String ltStaffRemoveTitle(String name);

  /// No description provided for @ltStaffRemoveBody.
  ///
  /// In es, this message translates to:
  /// **'Ya no podrá entrar. Sus ventas pasadas se quedan con su nombre.'**
  String get ltStaffRemoveBody;

  /// No description provided for @ltStaffLastOwner.
  ///
  /// In es, this message translates to:
  /// **'Debe quedar al menos un dueño.'**
  String get ltStaffLastOwner;

  /// No description provided for @ltStaffSelf.
  ///
  /// In es, this message translates to:
  /// **'No puedes quitarte a ti mismo.'**
  String get ltStaffSelf;

  /// No description provided for @ltBusinessTitle.
  ///
  /// In es, this message translates to:
  /// **'Datos del negocio'**
  String get ltBusinessTitle;

  /// No description provided for @ltBusinessHint.
  ///
  /// In es, this message translates to:
  /// **'Así salen en el ticket. Lo que dejes vacío no se imprime.'**
  String get ltBusinessHint;

  /// No description provided for @ltLegalName.
  ///
  /// In es, this message translates to:
  /// **'Razón social (opcional)'**
  String get ltLegalName;

  /// No description provided for @ltRfc.
  ///
  /// In es, this message translates to:
  /// **'RFC (opcional)'**
  String get ltRfc;

  /// No description provided for @ltBusinessSaved.
  ///
  /// In es, this message translates to:
  /// **'Datos guardados. El próximo ticket ya los usa.'**
  String get ltBusinessSaved;

  /// No description provided for @ltTabProducts.
  ///
  /// In es, this message translates to:
  /// **'Productos'**
  String get ltTabProducts;

  /// No description provided for @ltCategoryAdd.
  ///
  /// In es, this message translates to:
  /// **'Nueva categoría'**
  String get ltCategoryAdd;

  /// No description provided for @ltCategoryEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar categoría'**
  String get ltCategoryEdit;

  /// No description provided for @ltCategoryName.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la categoría'**
  String get ltCategoryName;

  /// No description provided for @ltCategory.
  ///
  /// In es, this message translates to:
  /// **'Categoría'**
  String get ltCategory;

  /// No description provided for @ltProductAdd.
  ///
  /// In es, this message translates to:
  /// **'Nuevo producto'**
  String get ltProductAdd;

  /// No description provided for @ltProductEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar producto'**
  String get ltProductEdit;

  /// No description provided for @ltProductName.
  ///
  /// In es, this message translates to:
  /// **'Nombre del producto'**
  String get ltProductName;

  /// No description provided for @ltProductCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 producto} other{{count} productos}}'**
  String ltProductCount(int count);

  /// No description provided for @ltNoProducts.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay productos. Crea una categoría y agrega el primero.'**
  String get ltNoProducts;

  /// No description provided for @ltHiddenName.
  ///
  /// In es, this message translates to:
  /// **'{name} (oculta)'**
  String ltHiddenName(String name);

  /// No description provided for @ltOnSale.
  ///
  /// In es, this message translates to:
  /// **'A la venta'**
  String get ltOnSale;

  /// No description provided for @ltHidden.
  ///
  /// In es, this message translates to:
  /// **'Oculto en Ventas'**
  String get ltHidden;

  /// No description provided for @ltShowInSales.
  ///
  /// In es, this message translates to:
  /// **'Mostrar en Ventas'**
  String get ltShowInSales;

  /// No description provided for @ltTax.
  ///
  /// In es, this message translates to:
  /// **'Impuesto'**
  String get ltTax;

  /// No description provided for @ltIeps.
  ///
  /// In es, this message translates to:
  /// **'Lleva IEPS'**
  String get ltIeps;

  /// No description provided for @ltPresentations.
  ///
  /// In es, this message translates to:
  /// **'Presentaciones y precios'**
  String get ltPresentations;

  /// No description provided for @ltPresentationsHint.
  ///
  /// In es, this message translates to:
  /// **'Una sola si se vende igual; varias si cambia el sabor o el tamaño.'**
  String get ltPresentationsHint;

  /// No description provided for @ltPresentationName.
  ///
  /// In es, this message translates to:
  /// **'Presentación'**
  String get ltPresentationName;

  /// No description provided for @ltPresentationAdd.
  ///
  /// In es, this message translates to:
  /// **'Agregar presentación'**
  String get ltPresentationAdd;

  /// No description provided for @ltPrice.
  ///
  /// In es, this message translates to:
  /// **'Precio'**
  String get ltPrice;

  /// No description provided for @ltPriceRule.
  ///
  /// In es, this message translates to:
  /// **'Precio mayor a 0'**
  String get ltPriceRule;

  /// No description provided for @ltTabBackup.
  ///
  /// In es, this message translates to:
  /// **'Respaldo'**
  String get ltTabBackup;

  /// No description provided for @bkTitle.
  ///
  /// In es, this message translates to:
  /// **'Respaldo de la tableta'**
  String get bkTitle;

  /// No description provided for @bkHint.
  ///
  /// In es, this message translates to:
  /// **'Sin servidor, los datos viven solo en esta tableta. Guarda un respaldo al cerrar cada día en Google Drive, una memoria USB o tu correo. Se guarda cifrado con una contraseña.'**
  String get bkHint;

  /// No description provided for @bkSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar respaldo'**
  String get bkSave;

  /// No description provided for @bkRestore.
  ///
  /// In es, this message translates to:
  /// **'Restaurar un respaldo'**
  String get bkRestore;

  /// No description provided for @bkNever.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay ningún respaldo. Guarda uno hoy.'**
  String get bkNever;

  /// No description provided for @bkLast.
  ///
  /// In es, this message translates to:
  /// **'Último respaldo: {when}'**
  String bkLast(String when);

  /// No description provided for @bkSaved.
  ///
  /// In es, this message translates to:
  /// **'Respaldo guardado.'**
  String get bkSaved;

  /// No description provided for @bkNotSaved.
  ///
  /// In es, this message translates to:
  /// **'No se guardó el respaldo.'**
  String get bkNotSaved;

  /// No description provided for @bkPasswordNewTitle.
  ///
  /// In es, this message translates to:
  /// **'Contraseña del respaldo'**
  String get bkPasswordNewTitle;

  /// No description provided for @bkPasswordTitle.
  ///
  /// In es, this message translates to:
  /// **'Contraseña del respaldo'**
  String get bkPasswordTitle;

  /// No description provided for @bkPasswordHint.
  ///
  /// In es, this message translates to:
  /// **'Sin esta contraseña nadie puede abrir el respaldo, ni nosotros. Anótala en un lugar seguro.'**
  String get bkPasswordHint;

  /// No description provided for @bkPassword.
  ///
  /// In es, this message translates to:
  /// **'Contraseña'**
  String get bkPassword;

  /// No description provided for @bkPasswordAgain.
  ///
  /// In es, this message translates to:
  /// **'Repite la contraseña'**
  String get bkPasswordAgain;

  /// No description provided for @bkPasswordRule.
  ///
  /// In es, this message translates to:
  /// **'Al menos {count} caracteres.'**
  String bkPasswordRule(int count);

  /// No description provided for @bkPasswordMismatch.
  ///
  /// In es, this message translates to:
  /// **'Las contraseñas no coinciden.'**
  String get bkPasswordMismatch;

  /// No description provided for @bkRestoreTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Restaurar un respaldo?'**
  String get bkRestoreTitle;

  /// No description provided for @bkRestoreWarning.
  ///
  /// In es, this message translates to:
  /// **'Todo lo que hay en esta tableta se reemplaza por el respaldo: ventas, empleados y productos. Después todos vuelven a entrar con su PIN.'**
  String get bkRestoreWarning;

  /// No description provided for @bkErrorPassword.
  ///
  /// In es, this message translates to:
  /// **'La contraseña no es correcta o el archivo no es un respaldo.'**
  String get bkErrorPassword;

  /// No description provided for @bkErrorVersion.
  ///
  /// In es, this message translates to:
  /// **'El respaldo es de una versión más nueva de la app. Actualiza la app primero.'**
  String get bkErrorVersion;

  /// No description provided for @bkErrorGeneric.
  ///
  /// In es, this message translates to:
  /// **'No se pudo completar. Intenta otra vez.'**
  String get bkErrorGeneric;

  /// No description provided for @bkRestoredSetup.
  ///
  /// In es, this message translates to:
  /// **'Respaldo restaurado. Entra con tu PIN.'**
  String get bkRestoredSetup;

  /// No description provided for @printerNetwork.
  ///
  /// In es, this message translates to:
  /// **'Red (Wi-Fi o cable)'**
  String get printerNetwork;

  /// No description provided for @printerBluetooth.
  ///
  /// In es, this message translates to:
  /// **'Bluetooth'**
  String get printerBluetooth;

  /// No description provided for @printerSending.
  ///
  /// In es, this message translates to:
  /// **'Enviando prueba…'**
  String get printerSending;

  /// No description provided for @printerTestAccents.
  ///
  /// In es, this message translates to:
  /// **'¿Ñandú? ¡Sí! Á É Í Ó Ú Ñ ü'**
  String get printerTestAccents;

  /// No description provided for @printerTestCut.
  ///
  /// In es, this message translates to:
  /// **'Si lees bien los acentos, todo está listo.'**
  String get printerTestCut;

  /// No description provided for @printerPaper.
  ///
  /// In es, this message translates to:
  /// **'Ancho del papel'**
  String get printerPaper;

  /// No description provided for @printerPaper80.
  ///
  /// In es, this message translates to:
  /// **'80 mm'**
  String get printerPaper80;

  /// No description provided for @printerPaper58.
  ///
  /// In es, this message translates to:
  /// **'58 mm'**
  String get printerPaper58;

  /// No description provided for @printerPaperHint.
  ///
  /// In es, this message translates to:
  /// **'La mayoría usa 80 mm. Elige 58 mm si el rollo es angosto (32 letras por renglón).'**
  String get printerPaperHint;

  /// No description provided for @printerCodePage.
  ///
  /// In es, this message translates to:
  /// **'Acentos y ñ'**
  String get printerCodePage;

  /// No description provided for @printerCodePageHint.
  ///
  /// In es, this message translates to:
  /// **'Si la prueba sale con símbolos raros, prueba otra opción.'**
  String get printerCodePageHint;

  /// No description provided for @printerCodePage1252.
  ///
  /// In es, this message translates to:
  /// **'Opción 1 (WPC1252, la más común)'**
  String get printerCodePage1252;

  /// No description provided for @printerCodePage850.
  ///
  /// In es, this message translates to:
  /// **'Opción 2 (PC850)'**
  String get printerCodePage850;

  /// No description provided for @printerCodePage858.
  ///
  /// In es, this message translates to:
  /// **'Opción 3 (PC858)'**
  String get printerCodePage858;

  /// No description provided for @btHint.
  ///
  /// In es, this message translates to:
  /// **'Primero empareja la impresora en Ajustes de Android › Bluetooth (PIN común: 0000 o 1234). Después elígela aquí.'**
  String get btHint;

  /// No description provided for @btNone.
  ///
  /// In es, this message translates to:
  /// **'No hay impresoras emparejadas en esta tableta.'**
  String get btNone;

  /// No description provided for @btRefresh.
  ///
  /// In es, this message translates to:
  /// **'Buscar otra vez'**
  String get btRefresh;

  /// No description provided for @btOff.
  ///
  /// In es, this message translates to:
  /// **'El Bluetooth está apagado. Enciéndelo y busca otra vez.'**
  String get btOff;

  /// No description provided for @btPermission.
  ///
  /// In es, this message translates to:
  /// **'La app necesita permiso de Bluetooth. Acéptalo y busca otra vez.'**
  String get btPermission;

  /// No description provided for @btConnect.
  ///
  /// In es, this message translates to:
  /// **'No se pudo conectar con la impresora. ¿Está encendida y cerca?'**
  String get btConnect;

  /// No description provided for @btUnavailable.
  ///
  /// In es, this message translates to:
  /// **'Este equipo no tiene Bluetooth disponible.'**
  String get btUnavailable;

  /// No description provided for @btPickFirst.
  ///
  /// In es, this message translates to:
  /// **'Elige una impresora primero.'**
  String get btPickFirst;

  /// No description provided for @ltRoleBakerHint.
  ///
  /// In es, this message translates to:
  /// **'Registra lo que sale del horno y las mermas. Necesita Producción encendida en Negocio.'**
  String get ltRoleBakerHint;

  /// No description provided for @ltProductionTitle.
  ///
  /// In es, this message translates to:
  /// **'Registrar producción en esta tableta'**
  String get ltProductionTitle;

  /// No description provided for @ltProductionHint.
  ///
  /// In es, this message translates to:
  /// **'Muestra Producción e Inventario al dueño, al gerente y al panadero. Apágalo si con una sola tableta no da tiempo de registrar todo.'**
  String get ltProductionHint;

  /// No description provided for @ltDemoLoad.
  ///
  /// In es, this message translates to:
  /// **'Cargar datos de prueba'**
  String get ltDemoLoad;

  /// No description provided for @ltDemoLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando datos de prueba…'**
  String get ltDemoLoading;

  /// No description provided for @ltDemoTitle.
  ///
  /// In es, this message translates to:
  /// **'Datos de prueba listos'**
  String get ltDemoTitle;

  /// No description provided for @ltDemoBody.
  ///
  /// In es, this message translates to:
  /// **'Se cargó una panadería de ejemplo con productos y una semana de ventas. Entra con cualquiera de estas personas:'**
  String get ltDemoBody;

  /// No description provided for @ltDemoPin.
  ///
  /// In es, this message translates to:
  /// **'PIN {pin}'**
  String ltDemoPin(String pin);

  /// No description provided for @ltDemoGo.
  ///
  /// In es, this message translates to:
  /// **'Ir a entrar'**
  String get ltDemoGo;

  /// No description provided for @drPick.
  ///
  /// In es, this message translates to:
  /// **'Fechas…'**
  String get drPick;

  /// No description provided for @drQuick.
  ///
  /// In es, this message translates to:
  /// **'Rápido'**
  String get drQuick;

  /// No description provided for @drLast7.
  ///
  /// In es, this message translates to:
  /// **'Últimos 7 días'**
  String get drLast7;

  /// No description provided for @drThisWeek.
  ///
  /// In es, this message translates to:
  /// **'Esta semana'**
  String get drThisWeek;

  /// No description provided for @drLastWeek.
  ///
  /// In es, this message translates to:
  /// **'Semana pasada'**
  String get drLastWeek;

  /// No description provided for @drThisMonth.
  ///
  /// In es, this message translates to:
  /// **'Este mes'**
  String get drThisMonth;

  /// No description provided for @drLastMonth.
  ///
  /// In es, this message translates to:
  /// **'Mes pasado'**
  String get drLastMonth;

  /// No description provided for @drLast30.
  ///
  /// In es, this message translates to:
  /// **'Últimos 30 días'**
  String get drLast30;

  /// No description provided for @drFrom.
  ///
  /// In es, this message translates to:
  /// **'Desde'**
  String get drFrom;

  /// No description provided for @drTo.
  ///
  /// In es, this message translates to:
  /// **'Hasta'**
  String get drTo;

  /// No description provided for @drPrevMonth.
  ///
  /// In es, this message translates to:
  /// **'Mes anterior'**
  String get drPrevMonth;

  /// No description provided for @drNextMonth.
  ///
  /// In es, this message translates to:
  /// **'Mes siguiente'**
  String get drNextMonth;

  /// No description provided for @drHint.
  ///
  /// In es, this message translates to:
  /// **'Toca un día para empezar y otro para terminar. Los días futuros no se pueden elegir.'**
  String get drHint;

  /// No description provided for @drApply.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Elige un día} =1{Ver 1 día} other{Ver {count} días}}'**
  String drApply(int count);

  /// No description provided for @ltSuggestions.
  ///
  /// In es, this message translates to:
  /// **'Sugerencias:'**
  String get ltSuggestions;

  /// No description provided for @ltSugSmall.
  ///
  /// In es, this message translates to:
  /// **'Chico'**
  String get ltSugSmall;

  /// No description provided for @ltSugLarge.
  ///
  /// In es, this message translates to:
  /// **'Grande'**
  String get ltSugLarge;

  /// No description provided for @ltSugSlice.
  ///
  /// In es, this message translates to:
  /// **'Rebanada'**
  String get ltSugSlice;

  /// No description provided for @ltIvaHint.
  ///
  /// In es, this message translates to:
  /// **'Pan y pasteles: 0 %. Café y refrescos: 16 %.'**
  String get ltIvaHint;

  /// No description provided for @ltIepsTitle.
  ///
  /// In es, this message translates to:
  /// **'IEPS'**
  String get ltIepsTitle;

  /// No description provided for @ltIepsNo.
  ///
  /// In es, this message translates to:
  /// **'No lleva'**
  String get ltIepsNo;

  /// No description provided for @ltIepsHint.
  ///
  /// In es, this message translates to:
  /// **'Botanas, galletas y bebidas azucaradas.'**
  String get ltIepsHint;

  /// No description provided for @ltPriceLater.
  ///
  /// In es, this message translates to:
  /// **'Puedes cambiar precios después; las ventas pasadas no cambian.'**
  String get ltPriceLater;

  /// No description provided for @ltSaveNext.
  ///
  /// In es, this message translates to:
  /// **'Guardar y agregar otro'**
  String get ltSaveNext;

  /// No description provided for @ltPreview.
  ///
  /// In es, this message translates to:
  /// **'Así se verá en Ventas'**
  String get ltPreview;

  /// No description provided for @ltPreviewTap.
  ///
  /// In es, this message translates to:
  /// **'Al tocarla'**
  String get ltPreviewTap;

  /// No description provided for @ltPreviewHint.
  ///
  /// In es, this message translates to:
  /// **'El color viene de la categoría. Al tocarla en Ventas se elige la presentación.'**
  String get ltPreviewHint;

  /// No description provided for @ltPreviewOne.
  ///
  /// In es, this message translates to:
  /// **'El color viene de la categoría. Con una sola presentación se agrega directo al ticket.'**
  String get ltPreviewOne;

  /// No description provided for @cashReasonPurchase.
  ///
  /// In es, this message translates to:
  /// **'Compra de insumos'**
  String get cashReasonPurchase;

  /// No description provided for @cashReasonPerson.
  ///
  /// In es, this message translates to:
  /// **'Pago a una persona'**
  String get cashReasonPerson;

  /// No description provided for @cashReasonSafeDrop.
  ///
  /// In es, this message translates to:
  /// **'Retiro a caja fuerte'**
  String get cashReasonSafeDrop;

  /// No description provided for @cashReasonChangeReturn.
  ///
  /// In es, this message translates to:
  /// **'Regreso de cambio'**
  String get cashReasonChangeReturn;

  /// No description provided for @cashWhyOut.
  ///
  /// In es, this message translates to:
  /// **'¿Para qué sale el dinero?'**
  String get cashWhyOut;

  /// No description provided for @cashWhyIn.
  ///
  /// In es, this message translates to:
  /// **'¿Para qué entra el dinero?'**
  String get cashWhyIn;

  /// No description provided for @cashHintPurchase.
  ///
  /// In es, this message translates to:
  /// **'Vasos, bolsas, gas, limpieza'**
  String get cashHintPurchase;

  /// No description provided for @cashHintPerson.
  ///
  /// In es, this message translates to:
  /// **'Ayudante, reparto, propina'**
  String get cashHintPerson;

  /// No description provided for @cashHintSupplier.
  ///
  /// In es, this message translates to:
  /// **'Harina, huevo, leche'**
  String get cashHintSupplier;

  /// No description provided for @cashHintSafeDrop.
  ///
  /// In es, this message translates to:
  /// **'Bajar el efectivo del cajón'**
  String get cashHintSafeDrop;

  /// No description provided for @cashHintBankDrop.
  ///
  /// In es, this message translates to:
  /// **'Lo lleva el encargado'**
  String get cashHintBankDrop;

  /// No description provided for @cashHintChangeFund.
  ///
  /// In es, this message translates to:
  /// **'Monedas y billetes para cambio'**
  String get cashHintChangeFund;

  /// No description provided for @cashHintChangeReturn.
  ///
  /// In es, this message translates to:
  /// **'Regresa cambio que se prestó'**
  String get cashHintChangeReturn;

  /// No description provided for @cashHintOther.
  ///
  /// In es, this message translates to:
  /// **'Hay que escribir qué pasó'**
  String get cashHintOther;

  /// No description provided for @cashWhatBought.
  ///
  /// In es, this message translates to:
  /// **'¿Qué se compró?'**
  String get cashWhatBought;

  /// No description provided for @cashWhatHappened.
  ///
  /// In es, this message translates to:
  /// **'¿Qué pasó?'**
  String get cashWhatHappened;

  /// No description provided for @cashDetailOptional.
  ///
  /// In es, this message translates to:
  /// **'Detalle (opcional)'**
  String get cashDetailOptional;

  /// No description provided for @cashWhatBoughtHint.
  ///
  /// In es, this message translates to:
  /// **'Por ejemplo: vasos y tapas, 2 paquetes'**
  String get cashWhatBoughtHint;

  /// No description provided for @cashPersonHint.
  ///
  /// In es, this message translates to:
  /// **'Por ejemplo: reparto de pedidos'**
  String get cashPersonHint;

  /// No description provided for @cashWhoPaid.
  ///
  /// In es, this message translates to:
  /// **'¿A quién se le pagó?'**
  String get cashWhoPaid;

  /// No description provided for @cashWhoPaidOptional.
  ///
  /// In es, this message translates to:
  /// **'¿A quién se le pagó? (opcional)'**
  String get cashWhoPaidOptional;

  /// No description provided for @cashWhoHint.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la persona o del negocio'**
  String get cashWhoHint;

  /// No description provided for @cashUsedBefore.
  ///
  /// In es, this message translates to:
  /// **'Usados antes:'**
  String get cashUsedBefore;

  /// No description provided for @cashWhatRequired.
  ///
  /// In es, this message translates to:
  /// **'Escribe qué se compró'**
  String get cashWhatRequired;

  /// No description provided for @cashWhoRequired.
  ///
  /// In es, this message translates to:
  /// **'Escribe a quién se le pagó'**
  String get cashWhoRequired;

  /// No description provided for @cashKeyBack.
  ///
  /// In es, this message translates to:
  /// **'Borrar'**
  String get cashKeyBack;

  /// No description provided for @cashOutAmount.
  ///
  /// In es, this message translates to:
  /// **'Sacar {amount}'**
  String cashOutAmount(String amount);

  /// No description provided for @cashInAmount.
  ///
  /// In es, this message translates to:
  /// **'Meter {amount}'**
  String cashInAmount(String amount);

  /// No description provided for @cashPutIn.
  ///
  /// In es, this message translates to:
  /// **'Meter efectivo'**
  String get cashPutIn;

  /// No description provided for @cashTakeOut.
  ///
  /// In es, this message translates to:
  /// **'Sacar efectivo'**
  String get cashTakeOut;

  /// No description provided for @cashShiftOf.
  ///
  /// In es, this message translates to:
  /// **'Turno de {name}'**
  String cashShiftOf(String name);

  /// No description provided for @cashOpenFor.
  ///
  /// In es, this message translates to:
  /// **'Abierto hace {hours} h {minutes} min'**
  String cashOpenFor(int hours, int minutes);

  /// No description provided for @cashDayTitle.
  ///
  /// In es, this message translates to:
  /// **'El día de la caja'**
  String get cashDayTitle;

  /// No description provided for @cashStepOpen.
  ///
  /// In es, this message translates to:
  /// **'Abrir con fondo'**
  String get cashStepOpen;

  /// No description provided for @cashStepOpenDetail.
  ///
  /// In es, this message translates to:
  /// **'{time} · contó {amount}'**
  String cashStepOpenDetail(String time, String amount);

  /// No description provided for @cashStepSell.
  ///
  /// In es, this message translates to:
  /// **'Vender'**
  String get cashStepSell;

  /// No description provided for @cashStepSellNone.
  ///
  /// In es, this message translates to:
  /// **'Todavía sin ventas'**
  String get cashStepSellNone;

  /// No description provided for @cashStepSellDetail.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 ticket} other{{count} tickets}} · última {time}'**
  String cashStepSellDetail(int count, String time);

  /// No description provided for @cashStepDrop.
  ///
  /// In es, this message translates to:
  /// **'Retiro a caja fuerte'**
  String get cashStepDrop;

  /// No description provided for @cashStepDropDone.
  ///
  /// In es, this message translates to:
  /// **'Hecho en este turno'**
  String get cashStepDropDone;

  /// No description provided for @cashStepDropLater.
  ///
  /// In es, this message translates to:
  /// **'Cuando pase de {amount}'**
  String cashStepDropLater(String amount);

  /// No description provided for @cashStepDropNow.
  ///
  /// In es, this message translates to:
  /// **'Sugerido: hay más de {amount}'**
  String cashStepDropNow(String amount);

  /// No description provided for @cashStepDropTell.
  ///
  /// In es, this message translates to:
  /// **'Avisa al encargado para hacer un retiro'**
  String get cashStepDropTell;

  /// No description provided for @cashStepClose.
  ///
  /// In es, this message translates to:
  /// **'Contar y cerrar'**
  String get cashStepClose;

  /// No description provided for @cashStepCloseDetail.
  ///
  /// In es, this message translates to:
  /// **'Conteo a ciegas y corte Z'**
  String get cashStepCloseDetail;

  /// No description provided for @cashStepBackup.
  ///
  /// In es, this message translates to:
  /// **'Respaldo del día'**
  String get cashStepBackup;

  /// No description provided for @cashStepBackupDetail.
  ///
  /// In es, this message translates to:
  /// **'Guárdalo en Administrar al cerrar'**
  String get cashStepBackupDetail;

  /// No description provided for @cashPutInHint.
  ///
  /// In es, this message translates to:
  /// **'Cambio, fondo extra'**
  String get cashPutInHint;

  /// No description provided for @cashTakeOutHint.
  ///
  /// In es, this message translates to:
  /// **'Compra, pago a alguien, retiro'**
  String get cashTakeOutHint;

  /// No description provided for @cashOpenDrawerHint.
  ///
  /// In es, this message translates to:
  /// **'Sin venta · queda registrado'**
  String get cashOpenDrawerHint;

  /// No description provided for @cashCloseHint.
  ///
  /// In es, this message translates to:
  /// **'Contar y sacar el corte Z'**
  String get cashCloseHint;

  /// No description provided for @cashShouldHave.
  ///
  /// In es, this message translates to:
  /// **'En el cajón debe haber'**
  String get cashShouldHave;

  /// No description provided for @cashBlindTitle.
  ///
  /// In es, this message translates to:
  /// **'Conteo a ciegas'**
  String get cashBlindTitle;

  /// No description provided for @cashBlindHint2.
  ///
  /// In es, this message translates to:
  /// **'Lo que debe haber se ve al cerrar el turno.'**
  String get cashBlindHint2;

  /// No description provided for @cashDropSuggested.
  ///
  /// In es, this message translates to:
  /// **'Retirar {amount} sugerido'**
  String cashDropSuggested(String amount);

  /// No description provided for @cashSalesCash.
  ///
  /// In es, this message translates to:
  /// **'Ventas efectivo'**
  String get cashSalesCash;

  /// No description provided for @cashIns.
  ///
  /// In es, this message translates to:
  /// **'Entradas'**
  String get cashIns;

  /// No description provided for @cashOuts.
  ///
  /// In es, this message translates to:
  /// **'Salidas'**
  String get cashOuts;

  /// No description provided for @cashMovementsTitle.
  ///
  /// In es, this message translates to:
  /// **'Movimientos del turno'**
  String get cashMovementsTitle;

  /// No description provided for @cashColTime.
  ///
  /// In es, this message translates to:
  /// **'Hora'**
  String get cashColTime;

  /// No description provided for @cashColKind.
  ///
  /// In es, this message translates to:
  /// **'Tipo'**
  String get cashColKind;

  /// No description provided for @cashColWhat.
  ///
  /// In es, this message translates to:
  /// **'Para qué · a quién'**
  String get cashColWhat;

  /// No description provided for @cashColWho.
  ///
  /// In es, this message translates to:
  /// **'Quién'**
  String get cashColWho;

  /// No description provided for @cashColAmount.
  ///
  /// In es, this message translates to:
  /// **'Monto'**
  String get cashColAmount;

  /// No description provided for @cashNoMovements.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay entradas ni salidas.'**
  String get cashNoMovements;

  /// No description provided for @cashKindIn.
  ///
  /// In es, this message translates to:
  /// **'Entrada'**
  String get cashKindIn;

  /// No description provided for @cashKindOut.
  ///
  /// In es, this message translates to:
  /// **'Salida'**
  String get cashKindOut;

  /// No description provided for @cashKindDrawer.
  ///
  /// In es, this message translates to:
  /// **'Cajón'**
  String get cashKindDrawer;

  /// No description provided for @cashDrawerNoSale.
  ///
  /// In es, this message translates to:
  /// **'Abierto sin venta'**
  String get cashDrawerNoSale;

  /// No description provided for @cashApprovedBy.
  ///
  /// In es, this message translates to:
  /// **'aprobó {name}'**
  String cashApprovedBy(String name);

  /// No description provided for @cashCorteX.
  ///
  /// In es, this message translates to:
  /// **'CORTE X'**
  String get cashCorteX;

  /// No description provided for @cashCorteXLive.
  ///
  /// In es, this message translates to:
  /// **'Corte X en vivo'**
  String get cashCorteXLive;

  /// No description provided for @cashPrint.
  ///
  /// In es, this message translates to:
  /// **'Imprimir'**
  String get cashPrint;

  /// No description provided for @cashXCash.
  ///
  /// In es, this message translates to:
  /// **'Efectivo'**
  String get cashXCash;

  /// No description provided for @cashXPrepaid.
  ///
  /// In es, this message translates to:
  /// **'Saldo cliente'**
  String get cashXPrepaid;

  /// No description provided for @cashXDeposits.
  ///
  /// In es, this message translates to:
  /// **'Anticipos'**
  String get cashXDeposits;

  /// No description provided for @cashXTotal.
  ///
  /// In es, this message translates to:
  /// **'VENTA TOTAL'**
  String get cashXTotal;

  /// No description provided for @cashPastHint.
  ///
  /// In es, this message translates to:
  /// **'Toca para ver o reimprimir'**
  String get cashPastHint;

  /// No description provided for @cashNoPastShifts.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay cortes en esta caja.'**
  String get cashNoPastShifts;

  /// No description provided for @cashBalanced.
  ///
  /// In es, this message translates to:
  /// **'Cuadró'**
  String get cashBalanced;

  /// No description provided for @cashShort.
  ///
  /// In es, this message translates to:
  /// **'Faltó {amount}'**
  String cashShort(String amount);

  /// No description provided for @cashOver.
  ///
  /// In es, this message translates to:
  /// **'Sobró {amount}'**
  String cashOver(String amount);

  /// No description provided for @cashPastWhen.
  ///
  /// In es, this message translates to:
  /// **'{when} · {name}'**
  String cashPastWhen(String when, String name);

  /// No description provided for @rpTabPulse.
  ///
  /// In es, this message translates to:
  /// **'¿Cómo vamos?'**
  String get rpTabPulse;

  /// No description provided for @rpTabProduction.
  ///
  /// In es, this message translates to:
  /// **'Producción vs venta'**
  String get rpTabProduction;

  /// No description provided for @rpWeekdays.
  ///
  /// In es, this message translates to:
  /// **'lunes,martes,miércoles,jueves,viernes,sábado,domingo'**
  String get rpWeekdays;

  /// No description provided for @rpWeekdaysShort.
  ///
  /// In es, this message translates to:
  /// **'Lun,Mar,Mié,Jue,Vie,Sáb,Dom'**
  String get rpWeekdaysShort;

  /// No description provided for @rpMonthsShort.
  ///
  /// In es, this message translates to:
  /// **'ene,feb,mar,abr,may,jun,jul,ago,sep,oct,nov,dic'**
  String get rpMonthsShort;

  /// No description provided for @rpShortDate.
  ///
  /// In es, this message translates to:
  /// **'{day} {month}'**
  String rpShortDate(int day, String month);

  /// No description provided for @rpNoCompare.
  ///
  /// In es, this message translates to:
  /// **'sin dato para comparar'**
  String get rpNoCompare;

  /// No description provided for @rpSame.
  ///
  /// In es, this message translates to:
  /// **'■ igual'**
  String get rpSame;

  /// No description provided for @rpPoints.
  ///
  /// In es, this message translates to:
  /// **'{change} pts'**
  String rpPoints(String change);

  /// No description provided for @rpVsLast.
  ///
  /// In es, this message translates to:
  /// **'vs {weekday} pasado'**
  String rpVsLast(String weekday);

  /// No description provided for @rpVsNormal.
  ///
  /// In es, this message translates to:
  /// **'vs promedio'**
  String get rpVsNormal;

  /// No description provided for @rpPulseDay.
  ///
  /// In es, this message translates to:
  /// **'{weekday} {date} · contra el {weekday} pasado y el promedio de los últimos 4'**
  String rpPulseDay(String weekday, String date);

  /// No description provided for @rpPulseUntil.
  ///
  /// In es, this message translates to:
  /// **'{weekday} {date}, hasta las {time} · contra el {weekday} pasado y el promedio de los últimos 4, a la misma hora'**
  String rpPulseUntil(String weekday, String date, String time);

  /// No description provided for @rpProjected.
  ///
  /// In es, this message translates to:
  /// **'Va a cerrar en ~{amount} si sigue igual'**
  String rpProjected(String amount);

  /// No description provided for @rpWasteNote.
  ///
  /// In es, this message translates to:
  /// **'{units, plural, =1{1 pieza} other{{units} piezas}} · {cost} a costo'**
  String rpWasteNote(int units, String cost);

  /// No description provided for @rpRunningTitle.
  ///
  /// In es, this message translates to:
  /// **'Venta acumulada de hoy'**
  String get rpRunningTitle;

  /// No description provided for @rpToday.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get rpToday;

  /// No description provided for @rpNormalDay.
  ///
  /// In es, this message translates to:
  /// **'{weekday} normal'**
  String rpNormalDay(String weekday);

  /// No description provided for @rpPeakHour.
  ///
  /// In es, this message translates to:
  /// **'Hora más fuerte: {from}–{to} h'**
  String rpPeakHour(int from, int to);

  /// No description provided for @rpAlertsTitle.
  ///
  /// In es, this message translates to:
  /// **'Para revisar hoy'**
  String get rpAlertsTitle;

  /// No description provided for @rpAlertsCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{sin avisos} =1{1 aviso} other{{count} avisos}} · se calculan solos'**
  String rpAlertsCount(int count);

  /// No description provided for @rpAlertsNone.
  ///
  /// In es, this message translates to:
  /// **'Todo en orden: nada se salió de lo normal.'**
  String get rpAlertsNone;

  /// No description provided for @rpAlertSoldOut.
  ///
  /// In es, this message translates to:
  /// **'{name} se agotó a las {time}'**
  String rpAlertSoldOut(String name, String time);

  /// No description provided for @rpAlertSoldOutDetail.
  ///
  /// In es, this message translates to:
  /// **'Un día normal se venden ~{pieces} más después de esa hora: unos {amount} que no entraron.'**
  String rpAlertSoldOutDetail(int pieces, String amount);

  /// No description provided for @rpSeeProduct.
  ///
  /// In es, this message translates to:
  /// **'Ver producto'**
  String get rpSeeProduct;

  /// No description provided for @rpAlertShort.
  ///
  /// In es, this message translates to:
  /// **'Los cortes de {name} salieron cortos {count} veces esta semana'**
  String rpAlertShort(String name, int count);

  /// No description provided for @rpAlertShortDetail.
  ///
  /// In es, this message translates to:
  /// **'Faltaron {amount} en total.'**
  String rpAlertShortDetail(String amount);

  /// No description provided for @rpSeeShifts.
  ///
  /// In es, this message translates to:
  /// **'Ver cortes'**
  String get rpSeeShifts;

  /// No description provided for @rpAlertDown.
  ///
  /// In es, this message translates to:
  /// **'{name} vendió {pct}% menos que un día normal'**
  String rpAlertDown(String name, int pct);

  /// No description provided for @rpAlertUp.
  ///
  /// In es, this message translates to:
  /// **'{name} vendió {pct}% más que un día normal'**
  String rpAlertUp(String name, int pct);

  /// No description provided for @rpAlertQty.
  ///
  /// In es, this message translates to:
  /// **'{quantity} piezas contra {normal} de costumbre a esta hora.'**
  String rpAlertQty(int quantity, int normal);

  /// No description provided for @rpAlertWaste.
  ///
  /// In es, this message translates to:
  /// **'La merma subió a {pct}'**
  String rpAlertWaste(String pct);

  /// No description provided for @rpAlertWasteDetail.
  ///
  /// In es, this message translates to:
  /// **'Un día normal es {pct}.'**
  String rpAlertWasteDetail(String pct);

  /// No description provided for @rpAlertOrders.
  ///
  /// In es, this message translates to:
  /// **'Mañana hay {count, plural, =1{1 pedido} other{{count} pedidos}}: {pieces} piezas'**
  String rpAlertOrders(int count, int pieces);

  /// No description provided for @rpAlertOrdersFirst.
  ///
  /// In es, this message translates to:
  /// **'El primero es a las {time}.'**
  String rpAlertOrdersFirst(String time);

  /// No description provided for @rpSeeOrders.
  ///
  /// In es, this message translates to:
  /// **'Ver pedidos'**
  String get rpSeeOrders;

  /// No description provided for @rpHeatTitle.
  ///
  /// In es, this message translates to:
  /// **'Cuándo se vende'**
  String get rpHeatTitle;

  /// No description provided for @rpLast4Weeks.
  ///
  /// In es, this message translates to:
  /// **'últimas 4 semanas'**
  String get rpLast4Weeks;

  /// No description provided for @rpHeatPeak.
  ///
  /// In es, this message translates to:
  /// **'Hora pico: {day} de {from} a {to} h.'**
  String rpHeatPeak(String day, int from, int to);

  /// No description provided for @rpMoversTitle.
  ///
  /// In es, this message translates to:
  /// **'Sube y baja hoy'**
  String get rpMoversTitle;

  /// No description provided for @rpMoversNone.
  ///
  /// In es, this message translates to:
  /// **'Nada se mueve mucho de lo normal.'**
  String get rpMoversNone;

  /// No description provided for @rpMoverQty.
  ///
  /// In es, this message translates to:
  /// **'{quantity} · normal {normal}'**
  String rpMoverQty(int quantity, int normal);

  /// No description provided for @rpCategory.
  ///
  /// In es, this message translates to:
  /// **'Categoría'**
  String get rpCategory;

  /// No description provided for @rpMake.
  ///
  /// In es, this message translates to:
  /// **'Hacer'**
  String get rpMake;

  /// No description provided for @rpOrdersCol.
  ///
  /// In es, this message translates to:
  /// **'De pedidos'**
  String get rpOrdersCol;

  /// No description provided for @rpLeft.
  ///
  /// In es, this message translates to:
  /// **'Sobró'**
  String get rpLeft;

  /// No description provided for @rpFilterAll.
  ///
  /// In es, this message translates to:
  /// **'Todos'**
  String get rpFilterAll;

  /// No description provided for @rpFilterSoldOut.
  ///
  /// In es, this message translates to:
  /// **'Se agotaron · {count}'**
  String rpFilterSoldOut(int count);

  /// No description provided for @rpFilterWaste.
  ///
  /// In es, this message translates to:
  /// **'Merma alta · {count}'**
  String rpFilterWaste(int count);

  /// No description provided for @rpProductionNone.
  ///
  /// In es, this message translates to:
  /// **'No hay producción ni ventas registradas este día.'**
  String get rpProductionNone;

  /// No description provided for @rpHowItWent.
  ///
  /// In es, this message translates to:
  /// **'Cómo quedó'**
  String get rpHowItWent;

  /// No description provided for @rpSoldOutCol.
  ///
  /// In es, this message translates to:
  /// **'¿Se agotó?'**
  String get rpSoldOutCol;

  /// No description provided for @rpTomorrow.
  ///
  /// In es, this message translates to:
  /// **'Mañana'**
  String get rpTomorrow;

  /// No description provided for @rpSoldOutAt.
  ///
  /// In es, this message translates to:
  /// **'Se agotó {time}'**
  String rpSoldOutAt(String time);

  /// No description provided for @rpForTomorrow.
  ///
  /// In es, this message translates to:
  /// **'Para mañana · {weekday} {date}'**
  String rpForTomorrow(String weekday, String date);

  /// No description provided for @rpForTomorrowHint.
  ///
  /// In es, this message translates to:
  /// **'Sugerencia con lo que se vendió en mostrador los últimos 4 {weekday}, los pedidos ya apartados y si se agotó.'**
  String rpForTomorrowHint(String weekday);

  /// No description provided for @rpTotalSuggested.
  ///
  /// In es, this message translates to:
  /// **'Total sugerido'**
  String get rpTotalSuggested;

  /// No description provided for @rpVsToday.
  ///
  /// In es, this message translates to:
  /// **'{change} contra hoy · incluye {orders} de pedidos'**
  String rpVsToday(String change, int orders);

  /// No description provided for @rpRaise.
  ///
  /// In es, this message translates to:
  /// **'Subir'**
  String get rpRaise;

  /// No description provided for @rpLower.
  ///
  /// In es, this message translates to:
  /// **'Bajar'**
  String get rpLower;

  /// No description provided for @rpOrdersTomorrow.
  ///
  /// In es, this message translates to:
  /// **'Pedidos de mañana'**
  String get rpOrdersTomorrow;

  /// No description provided for @rpOrdersPieces.
  ///
  /// In es, this message translates to:
  /// **'{tickets} · {pieces} pz'**
  String rpOrdersPieces(int tickets, int pieces);

  /// No description provided for @rpSuggestionNote.
  ///
  /// In es, this message translates to:
  /// **'Es una sugerencia: el panadero la puede cambiar antes de hornear.'**
  String get rpSuggestionNote;

  /// No description provided for @rpBakerList.
  ///
  /// In es, this message translates to:
  /// **'Descargar lista para el panadero'**
  String get rpBakerList;

  /// No description provided for @rpProductionHint.
  ///
  /// In es, this message translates to:
  /// **'Lo que se horneó, lo que se vendió y lo que sobró, producto por producto. Toca un producto para ver el detalle.'**
  String get rpProductionHint;

  /// No description provided for @rpMadeNote.
  ///
  /// In es, this message translates to:
  /// **'registrado en Producción'**
  String get rpMadeNote;

  /// No description provided for @rpSoldNote.
  ///
  /// In es, this message translates to:
  /// **'{pct}% de lo horneado'**
  String rpSoldNote(int pct);

  /// No description provided for @rpLeftNote.
  ///
  /// In es, this message translates to:
  /// **'pasa a día anterior o merma'**
  String get rpLeftNote;

  /// No description provided for @rpPiecesPct.
  ///
  /// In es, this message translates to:
  /// **'{count} pz · {pct}%'**
  String rpPiecesPct(int count, String pct);

  /// No description provided for @rpLost.
  ///
  /// In es, this message translates to:
  /// **'Venta perdida'**
  String get rpLost;

  /// No description provided for @rpLostNote.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{nada se agotó} =1{1 producto se agotó} other{{count} productos se agotaron}}'**
  String rpLostNote(int count);

  /// No description provided for @rpClose.
  ///
  /// In es, this message translates to:
  /// **'Cerrar'**
  String get rpClose;

  /// No description provided for @rpItemSub.
  ///
  /// In es, this message translates to:
  /// **'{category} · {weekday} {date}'**
  String rpItemSub(String category, String weekday, String date);

  /// No description provided for @rpMissing.
  ///
  /// In es, this message translates to:
  /// **'faltaron ~{count} pz'**
  String rpMissing(int count);

  /// No description provided for @rpHowItSold.
  ///
  /// In es, this message translates to:
  /// **'Cómo se vendió'**
  String get rpHowItSold;

  /// No description provided for @rpItemChartHint.
  ///
  /// In es, this message translates to:
  /// **'Línea: hoy. Punteada gris: un {weekday} normal. Línea negra: lo que se horneó.'**
  String rpItemChartHint(String weekday);

  /// No description provided for @rpPastDays.
  ///
  /// In es, this message translates to:
  /// **'{weekday} anteriores'**
  String rpPastDays(String weekday);

  /// No description provided for @rpNo.
  ///
  /// In es, this message translates to:
  /// **'no'**
  String get rpNo;

  /// No description provided for @rpCalcTitle.
  ///
  /// In es, this message translates to:
  /// **'Mañana {weekday}: cómo se calculó'**
  String rpCalcTitle(String weekday);

  /// No description provided for @rpCalcAverage.
  ///
  /// In es, this message translates to:
  /// **'Vendido en mostrador, prom. 4 {weekday}'**
  String rpCalcAverage(String weekday);

  /// No description provided for @rpCalcSoldOut.
  ///
  /// In es, this message translates to:
  /// **'Se agotó {count} de 4 veces'**
  String rpCalcSoldOut(int count);

  /// No description provided for @rpCalcOrders.
  ///
  /// In es, this message translates to:
  /// **'Pedidos de mañana'**
  String get rpCalcOrders;

  /// No description provided for @rpSuggested.
  ///
  /// In es, this message translates to:
  /// **'Sugerido'**
  String get rpSuggested;

  /// No description provided for @ltPriceList.
  ///
  /// In es, this message translates to:
  /// **'Cargar lista de precios'**
  String get ltPriceList;

  /// No description provided for @ltPriceListBody.
  ///
  /// In es, this message translates to:
  /// **'Se cargarán {count} productos de la lista de la panadería, cada uno por pieza con su precio. Los que ya existen solo cambian de precio.'**
  String ltPriceListBody(int count);

  /// No description provided for @ltPriceListHide.
  ///
  /// In es, this message translates to:
  /// **'Ocultar los productos que no están en la lista'**
  String get ltPriceListHide;

  /// No description provided for @ltPriceListHideHint.
  ///
  /// In es, this message translates to:
  /// **'Se apagan, no se borran: puedes volver a encenderlos aquí.'**
  String get ltPriceListHideHint;

  /// No description provided for @ltPriceListLoad.
  ///
  /// In es, this message translates to:
  /// **'Cargar'**
  String get ltPriceListLoad;

  /// No description provided for @ltPriceListDone.
  ///
  /// In es, this message translates to:
  /// **'Listo: {created} nuevos, {updated} con precio nuevo, {hidden} ocultos.'**
  String ltPriceListDone(int created, int updated, int hidden);

  /// No description provided for @ltPriceListError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar la lista de precios.'**
  String get ltPriceListError;

  /// No description provided for @rpBakerPrint.
  ///
  /// In es, this message translates to:
  /// **'Imprimir lista para el panadero'**
  String get rpBakerPrint;

  /// No description provided for @rpBakerPrinted.
  ///
  /// In es, this message translates to:
  /// **'Lista enviada a la impresora.'**
  String get rpBakerPrinted;

  /// No description provided for @rpBakerNoPrinter.
  ///
  /// In es, this message translates to:
  /// **'No se pudo imprimir. Revisa la impresora en Caja.'**
  String get rpBakerNoPrinter;

  /// No description provided for @rpBakerTitle.
  ///
  /// In es, this message translates to:
  /// **'Lista para el panadero'**
  String get rpBakerTitle;

  /// No description provided for @ltInsightsDate.
  ///
  /// In es, this message translates to:
  /// **'Día'**
  String get ltInsightsDate;

  /// No description provided for @adminViewCards.
  ///
  /// In es, this message translates to:
  /// **'Tarjetas'**
  String get adminViewCards;

  /// No description provided for @adminViewTable.
  ///
  /// In es, this message translates to:
  /// **'Tabla'**
  String get adminViewTable;

  /// No description provided for @catalogColProduct.
  ///
  /// In es, this message translates to:
  /// **'Producto'**
  String get catalogColProduct;

  /// No description provided for @catalogColCategory.
  ///
  /// In es, this message translates to:
  /// **'Categoría'**
  String get catalogColCategory;

  /// No description provided for @catalogColVariants.
  ///
  /// In es, this message translates to:
  /// **'Variantes'**
  String get catalogColVariants;

  /// No description provided for @catalogColPrice.
  ///
  /// In es, this message translates to:
  /// **'Precio'**
  String get catalogColPrice;

  /// No description provided for @staffOnTill.
  ///
  /// In es, this message translates to:
  /// **'En caja: {name}'**
  String staffOnTill(String name);

  /// No description provided for @adminEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar'**
  String get adminEdit;

  /// No description provided for @backofficeRememberMe.
  ///
  /// In es, this message translates to:
  /// **'Mantener sesión iniciada'**
  String get backofficeRememberMe;

  /// No description provided for @backofficeRememberMeHint.
  ///
  /// In es, this message translates to:
  /// **'Hasta 7 días en este equipo. No lo marques en una computadora compartida.'**
  String get backofficeRememberMeHint;

  /// No description provided for @backofficeSignedOutIdle.
  ///
  /// In es, this message translates to:
  /// **'Cerramos tu sesión tras 30 minutos sin actividad. Vuelve a entrar.'**
  String get backofficeSignedOutIdle;

  /// No description provided for @backofficeSessionExpired.
  ///
  /// In es, this message translates to:
  /// **'Tu sesión terminó. Vuelve a entrar.'**
  String get backofficeSessionExpired;

  /// No description provided for @salesKpiNet.
  ///
  /// In es, this message translates to:
  /// **'Venta neta'**
  String get salesKpiNet;

  /// No description provided for @salesKpiTickets.
  ///
  /// In es, this message translates to:
  /// **'Tickets'**
  String get salesKpiTickets;

  /// No description provided for @salesKpiAverage.
  ///
  /// In es, this message translates to:
  /// **'Ticket promedio'**
  String get salesKpiAverage;

  /// No description provided for @salesKpiRefunds.
  ///
  /// In es, this message translates to:
  /// **'Devoluciones'**
  String get salesKpiRefunds;

  /// No description provided for @salesKpiUp.
  ///
  /// In es, this message translates to:
  /// **'▲ {percent}% vs anterior'**
  String salesKpiUp(String percent);

  /// No description provided for @salesKpiDown.
  ///
  /// In es, this message translates to:
  /// **'▼ {percent}% vs anterior'**
  String salesKpiDown(String percent);

  /// No description provided for @salesKpiSame.
  ///
  /// In es, this message translates to:
  /// **'Igual que antes'**
  String get salesKpiSame;

  /// No description provided for @salesKpiNoPrevious.
  ///
  /// In es, this message translates to:
  /// **'Sin periodo previo'**
  String get salesKpiNoPrevious;

  /// No description provided for @salesKpiPickDates.
  ///
  /// In es, this message translates to:
  /// **'Elige fechas para ver las cifras del periodo.'**
  String get salesKpiPickDates;

  /// No description provided for @salesLast7Days.
  ///
  /// In es, this message translates to:
  /// **'Últimos 7 días'**
  String get salesLast7Days;

  /// No description provided for @salesFilterAll.
  ///
  /// In es, this message translates to:
  /// **'Todas'**
  String get salesFilterAll;

  /// No description provided for @salesFilterCompleted.
  ///
  /// In es, this message translates to:
  /// **'Completadas'**
  String get salesFilterCompleted;

  /// No description provided for @salesFilterRefunded.
  ///
  /// In es, this message translates to:
  /// **'Con devolución'**
  String get salesFilterRefunded;

  /// No description provided for @salesFilterVoided.
  ///
  /// In es, this message translates to:
  /// **'Canceladas'**
  String get salesFilterVoided;

  /// No description provided for @salesSearchHint.
  ///
  /// In es, this message translates to:
  /// **'Buscar folio o producto'**
  String get salesSearchHint;

  /// No description provided for @salesColBranch.
  ///
  /// In es, this message translates to:
  /// **'Sucursal'**
  String get salesColBranch;

  /// No description provided for @salesColProducts.
  ///
  /// In es, this message translates to:
  /// **'Productos'**
  String get salesColProducts;

  /// No description provided for @salesColPayment.
  ///
  /// In es, this message translates to:
  /// **'Pago'**
  String get salesColPayment;

  /// No description provided for @salesItemPreview.
  ///
  /// In es, this message translates to:
  /// **'{quantity} {product}'**
  String salesItemPreview(int quantity, String product);

  /// No description provided for @salesItemsMore.
  ///
  /// In es, this message translates to:
  /// **'+{count} más'**
  String salesItemsMore(int count);

  /// No description provided for @salesPayCash.
  ///
  /// In es, this message translates to:
  /// **'Efectivo'**
  String get salesPayCash;

  /// No description provided for @salesPayPrepaid.
  ///
  /// In es, this message translates to:
  /// **'Saldo de cliente'**
  String get salesPayPrepaid;

  /// No description provided for @salesPaymentPrepaid.
  ///
  /// In es, this message translates to:
  /// **'Saldo del cliente {amount}'**
  String salesPaymentPrepaid(String amount);

  /// No description provided for @salesShowing.
  ///
  /// In es, this message translates to:
  /// **'Mostrando {shown} de {total}'**
  String salesShowing(int shown, int total);

  /// No description provided for @salesDetailWhen.
  ///
  /// In es, this message translates to:
  /// **'{date} · {branch} · {device}'**
  String salesDetailWhen(String date, String branch, String device);

  /// No description provided for @salesDetailCashier.
  ///
  /// In es, this message translates to:
  /// **'Atendió {name}'**
  String salesDetailCashier(String name);

  /// No description provided for @salesCopyFolio.
  ///
  /// In es, this message translates to:
  /// **'Copiar folio'**
  String get salesCopyFolio;

  /// No description provided for @salesFolioCopied.
  ///
  /// In es, this message translates to:
  /// **'Folio copiado'**
  String get salesFolioCopied;

  /// No description provided for @salesTillActionsHint.
  ///
  /// In es, this message translates to:
  /// **'Las devoluciones y la reimpresión del ticket se hacen en la caja de la sucursal con este folio.'**
  String get salesTillActionsHint;

  /// No description provided for @salesExportExcel.
  ///
  /// In es, this message translates to:
  /// **'Exportar Excel'**
  String get salesExportExcel;

  /// No description provided for @receiptColQty.
  ///
  /// In es, this message translates to:
  /// **'CANT'**
  String get receiptColQty;

  /// No description provided for @receiptColProduct.
  ///
  /// In es, this message translates to:
  /// **'PRODUCTO'**
  String get receiptColProduct;

  /// No description provided for @receiptColUnit.
  ///
  /// In es, this message translates to:
  /// **'P/U'**
  String get receiptColUnit;

  /// No description provided for @receiptColAmount.
  ///
  /// In es, this message translates to:
  /// **'IMPORTE'**
  String get receiptColAmount;

  /// No description provided for @receiptDayOldWas.
  ///
  /// In es, this message translates to:
  /// **'Día anterior, antes {full}'**
  String receiptDayOldWas(String full);

  /// No description provided for @receiptEach.
  ///
  /// In es, this message translates to:
  /// **'{price} c/u'**
  String receiptEach(String price);

  /// No description provided for @receiptQrHint.
  ///
  /// In es, this message translates to:
  /// **'Escanee el código'**
  String get receiptQrHint;

  /// No description provided for @receiptSaved.
  ///
  /// In es, this message translates to:
  /// **'Hoy ahorró {amount}'**
  String receiptSaved(String amount);

  /// No description provided for @receiptFolioLabel.
  ///
  /// In es, this message translates to:
  /// **'Folio'**
  String get receiptFolioLabel;

  /// No description provided for @receiptDateLabel.
  ///
  /// In es, this message translates to:
  /// **'Fecha'**
  String get receiptDateLabel;

  /// No description provided for @receiptServedLabel.
  ///
  /// In es, this message translates to:
  /// **'Atendió'**
  String get receiptServedLabel;

  /// No description provided for @receiptPieces.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 pieza} other{{count} piezas}}'**
  String receiptPieces(int count);

  /// No description provided for @receiptThanksArtisan.
  ///
  /// In es, this message translates to:
  /// **'Gracias por preferirnos'**
  String get receiptThanksArtisan;

  /// No description provided for @navTicket.
  ///
  /// In es, this message translates to:
  /// **'Ticket'**
  String get navTicket;

  /// No description provided for @tkTitle.
  ///
  /// In es, this message translates to:
  /// **'Diseño del ticket'**
  String get tkTitle;

  /// No description provided for @tkHint.
  ///
  /// In es, this message translates to:
  /// **'Elija cómo se ve el ticket que imprimen las cajas. Los cambios llegan a las tabletas al sincronizar.'**
  String get tkHint;

  /// No description provided for @tkHintLight.
  ///
  /// In es, this message translates to:
  /// **'Elija cómo se ve el ticket que imprime esta tableta.'**
  String get tkHintLight;

  /// No description provided for @tkBusiness.
  ///
  /// In es, this message translates to:
  /// **'Datos del negocio'**
  String get tkBusiness;

  /// No description provided for @tkDesign.
  ///
  /// In es, this message translates to:
  /// **'Diseño'**
  String get tkDesign;

  /// No description provided for @tkDesignClassic.
  ///
  /// In es, this message translates to:
  /// **'Clásica'**
  String get tkDesignClassic;

  /// No description provided for @tkDesignClassicHint.
  ///
  /// In es, this message translates to:
  /// **'Centrada, con el total en franja negra'**
  String get tkDesignClassicHint;

  /// No description provided for @tkDesignClassicSaver.
  ///
  /// In es, this message translates to:
  /// **'Clásica, ahorro de tinta'**
  String get tkDesignClassicSaver;

  /// No description provided for @tkDesignClassicSaverHint.
  ///
  /// In es, this message translates to:
  /// **'El total entre líneas dobles, sin fondo negro'**
  String get tkDesignClassicSaverHint;

  /// No description provided for @tkDesignModern.
  ///
  /// In es, this message translates to:
  /// **'Moderna'**
  String get tkDesignModern;

  /// No description provided for @tkDesignModernHint.
  ///
  /// In es, this message translates to:
  /// **'Logotipo a la izquierda y código QR'**
  String get tkDesignModernHint;

  /// No description provided for @tkDesignArtisan.
  ///
  /// In es, this message translates to:
  /// **'Artesanal'**
  String get tkDesignArtisan;

  /// No description provided for @tkDesignArtisanHint.
  ///
  /// In es, this message translates to:
  /// **'Adornos y lo que ahorró el cliente'**
  String get tkDesignArtisanHint;

  /// No description provided for @tkLogo.
  ///
  /// In es, this message translates to:
  /// **'Logotipo'**
  String get tkLogo;

  /// No description provided for @tkLogoHint.
  ///
  /// In es, this message translates to:
  /// **'PNG o JPG, de preferencia con fondo blanco. Se convierte a blanco y negro para la impresora.'**
  String get tkLogoHint;

  /// No description provided for @tkLogoUpload.
  ///
  /// In es, this message translates to:
  /// **'Subir logotipo'**
  String get tkLogoUpload;

  /// No description provided for @tkLogoRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar'**
  String get tkLogoRemove;

  /// No description provided for @tkLogoSize.
  ///
  /// In es, this message translates to:
  /// **'Tamaño'**
  String get tkLogoSize;

  /// No description provided for @tkLogoSmall.
  ///
  /// In es, this message translates to:
  /// **'Chico'**
  String get tkLogoSmall;

  /// No description provided for @tkLogoMedium.
  ///
  /// In es, this message translates to:
  /// **'Mediano'**
  String get tkLogoMedium;

  /// No description provided for @tkLogoLarge.
  ///
  /// In es, this message translates to:
  /// **'Grande'**
  String get tkLogoLarge;

  /// No description provided for @tkLogoError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo leer la imagen. Pruebe con un PNG o JPG.'**
  String get tkLogoError;

  /// No description provided for @tkQr.
  ///
  /// In es, this message translates to:
  /// **'Código QR (opcional)'**
  String get tkQr;

  /// No description provided for @tkQrHint.
  ///
  /// In es, this message translates to:
  /// **'A dónde lleva: página de facturación, WhatsApp o Instagram. Si se deja vacío, no se imprime.'**
  String get tkQrHint;

  /// No description provided for @tkPreview.
  ///
  /// In es, this message translates to:
  /// **'Vista previa'**
  String get tkPreview;

  /// No description provided for @tkSaved.
  ///
  /// In es, this message translates to:
  /// **'Diseño del ticket guardado'**
  String get tkSaved;

  /// No description provided for @tkLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar el diseño del ticket.'**
  String get tkLoadError;

  /// No description provided for @oaKpiCustomers.
  ///
  /// In es, this message translates to:
  /// **'Clientes'**
  String get oaKpiCustomers;

  /// No description provided for @oaKpiCustomersSub.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Ninguno con pedido fijo} =1{1 con pedido fijo} other{{count} con pedido fijo}}'**
  String oaKpiCustomersSub(int count);

  /// No description provided for @oaKpiOwed.
  ///
  /// In es, this message translates to:
  /// **'Por cobrar'**
  String get oaKpiOwed;

  /// No description provided for @oaKpiOwedSub.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Nadie debe} =1{1 cliente con adeudo} other{{count} clientes con adeudo}}'**
  String oaKpiOwedSub(int count);

  /// No description provided for @oaKpiToday.
  ///
  /// In es, this message translates to:
  /// **'Pedidos de hoy'**
  String get oaKpiToday;

  /// No description provided for @oaKpiTodaySub.
  ///
  /// In es, this message translates to:
  /// **'{done} entregados · {pending} pendientes'**
  String oaKpiTodaySub(int done, int pending);

  /// No description provided for @oaKpiWeekly.
  ///
  /// In es, this message translates to:
  /// **'Pedidos fijos por semana'**
  String get oaKpiWeekly;

  /// No description provided for @oaKpiWeeklySub.
  ///
  /// In es, this message translates to:
  /// **'Lo que suman los pedidos fijos activos'**
  String get oaKpiWeeklySub;

  /// No description provided for @oaFilterAll.
  ///
  /// In es, this message translates to:
  /// **'Todos'**
  String get oaFilterAll;

  /// No description provided for @oaFilterOwing.
  ///
  /// In es, this message translates to:
  /// **'Con adeudo'**
  String get oaFilterOwing;

  /// No description provided for @oaFilterStanding.
  ///
  /// In es, this message translates to:
  /// **'Pedido fijo'**
  String get oaFilterStanding;

  /// No description provided for @oaFilterToday.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get oaFilterToday;

  /// No description provided for @oaFilterPaused.
  ///
  /// In es, this message translates to:
  /// **'Pausados'**
  String get oaFilterPaused;

  /// No description provided for @oaViewTable.
  ///
  /// In es, this message translates to:
  /// **'Tabla'**
  String get oaViewTable;

  /// No description provided for @oaViewCards.
  ///
  /// In es, this message translates to:
  /// **'Tarjetas'**
  String get oaViewCards;

  /// No description provided for @oaColCustomer.
  ///
  /// In es, this message translates to:
  /// **'Cliente'**
  String get oaColCustomer;

  /// No description provided for @oaColStanding.
  ///
  /// In es, this message translates to:
  /// **'Pedido fijo'**
  String get oaColStanding;

  /// No description provided for @oaColNext.
  ///
  /// In es, this message translates to:
  /// **'Próxima entrega'**
  String get oaColNext;

  /// No description provided for @oaColState.
  ///
  /// In es, this message translates to:
  /// **'Estado'**
  String get oaColState;

  /// No description provided for @oaColBalance.
  ///
  /// In es, this message translates to:
  /// **'Saldo'**
  String get oaColBalance;

  /// No description provided for @oaNoStanding.
  ///
  /// In es, this message translates to:
  /// **'Sin pedido fijo'**
  String get oaNoStanding;

  /// No description provided for @oaStateActive.
  ///
  /// In es, this message translates to:
  /// **'Activo'**
  String get oaStateActive;

  /// No description provided for @oaStatePaused.
  ///
  /// In es, this message translates to:
  /// **'Pausado'**
  String get oaStatePaused;

  /// No description provided for @oaStatePausedUntil.
  ///
  /// In es, this message translates to:
  /// **'Pausado hasta {date}'**
  String oaStatePausedUntil(String date);

  /// No description provided for @oaStateNone.
  ///
  /// In es, this message translates to:
  /// **'Sin pedidos'**
  String get oaStateNone;

  /// No description provided for @oaOwes.
  ///
  /// In es, this message translates to:
  /// **'Debe {amount}'**
  String oaOwes(String amount);

  /// No description provided for @oaUpToDate.
  ///
  /// In es, this message translates to:
  /// **'Al corriente'**
  String get oaUpToDate;

  /// No description provided for @oaInFavor.
  ///
  /// In es, this message translates to:
  /// **'A favor {amount}'**
  String oaInFavor(String amount);

  /// No description provided for @oaNextToday.
  ///
  /// In es, this message translates to:
  /// **'Hoy {time}'**
  String oaNextToday(String time);

  /// No description provided for @oaNextTomorrow.
  ///
  /// In es, this message translates to:
  /// **'Mañana {time}'**
  String oaNextTomorrow(String time);

  /// No description provided for @oaNextOn.
  ///
  /// In es, this message translates to:
  /// **'{date} {time}'**
  String oaNextOn(String date, String time);

  /// No description provided for @oaWeekdaysShort.
  ///
  /// In es, this message translates to:
  /// **'lun,mar,mié,jue,vie,sáb,dom'**
  String get oaWeekdaysShort;

  /// No description provided for @oaMonthsShort.
  ///
  /// In es, this message translates to:
  /// **'ene,feb,mar,abr,may,jun,jul,ago,sep,oct,nov,dic'**
  String get oaMonthsShort;

  /// No description provided for @oaExport.
  ///
  /// In es, this message translates to:
  /// **'Exportar'**
  String get oaExport;

  /// No description provided for @oaExported.
  ///
  /// In es, this message translates to:
  /// **'Lista descargada: {name}'**
  String oaExported(String name);

  /// No description provided for @oaCsvHeader.
  ///
  /// In es, this message translates to:
  /// **'Cliente,Teléfono,Pedido fijo,Próxima entrega,Estado,Saldo'**
  String get oaCsvHeader;

  /// No description provided for @oaPay.
  ///
  /// In es, this message translates to:
  /// **'Registrar pago'**
  String get oaPay;

  /// No description provided for @oaPayTitle.
  ///
  /// In es, this message translates to:
  /// **'Pago de {name}'**
  String oaPayTitle(String name);

  /// No description provided for @oaPayHint.
  ///
  /// In es, this message translates to:
  /// **'Para pagos recibidos fuera de la caja: transferencia, tarjeta o efectivo entregado en oficina. No se suma al efectivo de ningún turno.'**
  String get oaPayHint;

  /// No description provided for @oaPayAmount.
  ///
  /// In es, this message translates to:
  /// **'Importe'**
  String get oaPayAmount;

  /// No description provided for @oaPayMethod.
  ///
  /// In es, this message translates to:
  /// **'Forma de pago'**
  String get oaPayMethod;

  /// No description provided for @oaMethodCash.
  ///
  /// In es, this message translates to:
  /// **'Efectivo'**
  String get oaMethodCash;

  /// No description provided for @oaMethodTransfer.
  ///
  /// In es, this message translates to:
  /// **'Transferencia'**
  String get oaMethodTransfer;

  /// No description provided for @oaMethodCard.
  ///
  /// In es, this message translates to:
  /// **'Tarjeta'**
  String get oaMethodCard;

  /// No description provided for @oaPayNote.
  ///
  /// In es, this message translates to:
  /// **'Nota (opcional)'**
  String get oaPayNote;

  /// No description provided for @oaPayNoteHint.
  ///
  /// In es, this message translates to:
  /// **'Ej. referencia de la transferencia'**
  String get oaPayNoteHint;

  /// No description provided for @oaPayDone.
  ///
  /// In es, this message translates to:
  /// **'Pago registrado'**
  String get oaPayDone;

  /// No description provided for @oaPayInvalid.
  ///
  /// In es, this message translates to:
  /// **'Escriba un importe mayor a cero.'**
  String get oaPayInvalid;

  /// No description provided for @oaPayAll.
  ///
  /// In es, this message translates to:
  /// **'Todo lo que debe ({amount})'**
  String oaPayAll(String amount);

  /// No description provided for @oaBalanceOwes.
  ///
  /// In es, this message translates to:
  /// **'DEBE'**
  String get oaBalanceOwes;

  /// No description provided for @oaBalanceFavor.
  ///
  /// In es, this message translates to:
  /// **'SALDO A FAVOR'**
  String get oaBalanceFavor;

  /// No description provided for @oaBalanceZero.
  ///
  /// In es, this message translates to:
  /// **'AL CORRIENTE'**
  String get oaBalanceZero;

  /// No description provided for @oaOrdersTitle.
  ///
  /// In es, this message translates to:
  /// **'PEDIDOS'**
  String get oaOrdersTitle;

  /// No description provided for @oaMovementsTitle.
  ///
  /// In es, this message translates to:
  /// **'ÚLTIMOS MOVIMIENTOS'**
  String get oaMovementsTitle;

  /// No description provided for @oaNoOrders.
  ///
  /// In es, this message translates to:
  /// **'Sin pedidos todavía.'**
  String get oaNoOrders;

  /// No description provided for @oaNoMovements.
  ///
  /// In es, this message translates to:
  /// **'Sin movimientos todavía.'**
  String get oaNoMovements;

  /// No description provided for @oaPickCustomer.
  ///
  /// In es, this message translates to:
  /// **'Elija un cliente para ver sus pedidos, saldo y movimientos.'**
  String get oaPickCustomer;

  /// No description provided for @oaNoMatches.
  ///
  /// In es, this message translates to:
  /// **'Ningún cliente con este filtro.'**
  String get oaNoMatches;

  /// No description provided for @oaEntryMethod.
  ///
  /// In es, this message translates to:
  /// **'{kind} · {method}'**
  String oaEntryMethod(String kind, String method);

  /// No description provided for @oaEntryPayment.
  ///
  /// In es, this message translates to:
  /// **'Pago'**
  String get oaEntryPayment;

  /// No description provided for @oaFilterCount.
  ///
  /// In es, this message translates to:
  /// **'{label}  {count}'**
  String oaFilterCount(String label, int count);

  /// No description provided for @kioskTitle.
  ///
  /// In es, this message translates to:
  /// **'Modo kiosko'**
  String get kioskTitle;

  /// No description provided for @kioskTooltip.
  ///
  /// In es, this message translates to:
  /// **'Modo kiosko (bloquear la tableta)'**
  String get kioskTooltip;

  /// No description provided for @kioskIntro.
  ///
  /// In es, this message translates to:
  /// **'Deja la tableta solo con esta app: sin Inicio, sin notificaciones y sin poder desinstalarla. Se abre sola al encender.'**
  String get kioskIntro;

  /// No description provided for @kioskNotOwner.
  ///
  /// In es, this message translates to:
  /// **'Esta tableta aún no está preparada para el modo kiosko completo: hay que restablecerla y conectarla una vez a la Mac. Mientras, puedes fijar la pantalla (se quita con el PIN de la tableta).'**
  String get kioskNotOwner;

  /// No description provided for @kioskStateOn.
  ///
  /// In es, this message translates to:
  /// **'Activo: la tableta solo abre esta app.'**
  String get kioskStateOn;

  /// No description provided for @kioskStateOff.
  ///
  /// In es, this message translates to:
  /// **'Desactivado.'**
  String get kioskStateOff;

  /// No description provided for @kioskStatePinned.
  ///
  /// In es, this message translates to:
  /// **'Pantalla fijada en esta app.'**
  String get kioskStatePinned;

  /// No description provided for @kioskEnable.
  ///
  /// In es, this message translates to:
  /// **'Activar modo kiosko'**
  String get kioskEnable;

  /// No description provided for @kioskPin.
  ///
  /// In es, this message translates to:
  /// **'Fijar pantalla'**
  String get kioskPin;

  /// No description provided for @kioskDisable.
  ///
  /// In es, this message translates to:
  /// **'Desactivar'**
  String get kioskDisable;

  /// No description provided for @kioskMaintenance.
  ///
  /// In es, this message translates to:
  /// **'Mantenimiento'**
  String get kioskMaintenance;

  /// No description provided for @kioskMaintenanceHint.
  ///
  /// In es, this message translates to:
  /// **'Libera la tableta y abre Ajustes de Android (por ejemplo, para cambiar el Wi-Fi). Al volver a la app se bloquea de nuevo.'**
  String get kioskMaintenanceHint;

  /// No description provided for @kioskRelease.
  ///
  /// In es, this message translates to:
  /// **'Quitar el control de la tableta'**
  String get kioskRelease;

  /// No description provided for @kioskReleaseConfirm.
  ///
  /// In es, this message translates to:
  /// **'Se apaga el modo kiosko y la tableta queda libre: se puede desinstalar apps, entrar a Ajustes y agregar cuentas. Puedes volver a activarlo cuando quieras desde aquí. ¿Continuar?'**
  String get kioskReleaseConfirm;

  /// No description provided for @kioskReleaseForever.
  ///
  /// In es, this message translates to:
  /// **'Liberar para siempre'**
  String get kioskReleaseForever;

  /// No description provided for @kioskReleaseForeverConfirm.
  ///
  /// In es, this message translates to:
  /// **'La app dejará de administrar la tableta por completo. Ya no podrá volver a activar el modo kiosko desde aquí: habrá que conectarla por USB a la computadora (o restablecerla). Úsalo solo para retirar la tableta. ¿Continuar?'**
  String get kioskReleaseForeverConfirm;

  /// No description provided for @kioskError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo: {message}'**
  String kioskError(String message);

  /// No description provided for @tkScopeCompany.
  ///
  /// In es, this message translates to:
  /// **'Empresa'**
  String get tkScopeCompany;

  /// No description provided for @tkScopeHint.
  ///
  /// In es, this message translates to:
  /// **'Empresa: lo que comparten todas las sucursales. Cada sucursal pone su dirección y teléfono, y si lo necesita, su propio nombre, pie, diseño, logo y QR.'**
  String get tkScopeHint;

  /// No description provided for @tkCompanyAddressNote.
  ///
  /// In es, this message translates to:
  /// **'La dirección y el teléfono que imprime el ticket se capturan en cada sucursal.'**
  String get tkCompanyAddressNote;

  /// No description provided for @tkBranchData.
  ///
  /// In es, this message translates to:
  /// **'Datos de la sucursal'**
  String get tkBranchData;

  /// No description provided for @tkBranchAddressMissing.
  ///
  /// In es, this message translates to:
  /// **'Falta la dirección: el ticket de esta sucursal no imprime ninguna hasta que la captures.'**
  String get tkBranchAddressMissing;

  /// No description provided for @tkSameAsCompany.
  ///
  /// In es, this message translates to:
  /// **'Igual que la empresa'**
  String get tkSameAsCompany;

  /// No description provided for @tkOwn.
  ///
  /// In es, this message translates to:
  /// **'Propio'**
  String get tkOwn;

  /// No description provided for @tkStyle.
  ///
  /// In es, this message translates to:
  /// **'Diseño, logo y QR'**
  String get tkStyle;

  /// No description provided for @tkCompanyValue.
  ///
  /// In es, this message translates to:
  /// **'De la empresa: {value}'**
  String tkCompanyValue(String value);

  /// No description provided for @tkBranchSaved.
  ///
  /// In es, this message translates to:
  /// **'Ticket de {branch} guardado'**
  String tkBranchSaved(String branch);

  /// No description provided for @rpTabCollections.
  ///
  /// In es, this message translates to:
  /// **'Cobranza'**
  String get rpTabCollections;

  /// No description provided for @rrVsPrevious.
  ///
  /// In es, this message translates to:
  /// **'{change} vs periodo anterior'**
  String rrVsPrevious(String change);

  /// No description provided for @rrTrend.
  ///
  /// In es, this message translates to:
  /// **'Venta por día'**
  String get rrTrend;

  /// No description provided for @rrTrendLegend.
  ///
  /// In es, this message translates to:
  /// **'Color: este periodo · gris: periodo anterior'**
  String get rrTrendLegend;

  /// No description provided for @rrBottom.
  ///
  /// In es, this message translates to:
  /// **'Menos vendidos'**
  String get rrBottom;

  /// No description provided for @rrNoSales.
  ///
  /// In es, this message translates to:
  /// **'Sin ventas en este periodo'**
  String get rrNoSales;

  /// No description provided for @rrShare.
  ///
  /// In es, this message translates to:
  /// **'% del total'**
  String get rrShare;

  /// No description provided for @rrSearchProduct.
  ///
  /// In es, this message translates to:
  /// **'Buscar producto'**
  String get rrSearchProduct;

  /// No description provided for @rrNetAfterRefunds.
  ///
  /// In es, this message translates to:
  /// **'Neto'**
  String get rrNetAfterRefunds;

  /// No description provided for @rrOwed.
  ///
  /// In es, this message translates to:
  /// **'Por cobrar'**
  String get rrOwed;

  /// No description provided for @rrOwing.
  ///
  /// In es, this message translates to:
  /// **'Clientes que deben'**
  String get rrOwing;

  /// No description provided for @rrCredit.
  ///
  /// In es, this message translates to:
  /// **'Saldo a favor'**
  String get rrCredit;

  /// No description provided for @rrCollected.
  ///
  /// In es, this message translates to:
  /// **'Cobrado en el periodo'**
  String get rrCollected;

  /// No description provided for @rrMethodCash.
  ///
  /// In es, this message translates to:
  /// **'Efectivo'**
  String get rrMethodCash;

  /// No description provided for @rrMethodTransfer.
  ///
  /// In es, this message translates to:
  /// **'Transferencia'**
  String get rrMethodTransfer;

  /// No description provided for @rrMethodCard.
  ///
  /// In es, this message translates to:
  /// **'Tarjeta'**
  String get rrMethodCard;

  /// No description provided for @rrMethodTill.
  ///
  /// In es, this message translates to:
  /// **'En caja'**
  String get rrMethodTill;

  /// No description provided for @rrAging.
  ///
  /// In es, this message translates to:
  /// **'Antigüedad de la deuda'**
  String get rrAging;

  /// No description provided for @rrAging07.
  ///
  /// In es, this message translates to:
  /// **'0 a 7 días'**
  String get rrAging07;

  /// No description provided for @rrAging830.
  ///
  /// In es, this message translates to:
  /// **'8 a 30 días'**
  String get rrAging830;

  /// No description provided for @rrAging3160.
  ///
  /// In es, this message translates to:
  /// **'31 a 60 días'**
  String get rrAging3160;

  /// No description provided for @rrAging61.
  ///
  /// In es, this message translates to:
  /// **'Más de 60 días'**
  String get rrAging61;

  /// No description provided for @rrDebtors.
  ///
  /// In es, this message translates to:
  /// **'Quién debe'**
  String get rrDebtors;

  /// No description provided for @rrCustomer.
  ///
  /// In es, this message translates to:
  /// **'Cliente'**
  String get rrCustomer;

  /// No description provided for @rrBalance.
  ///
  /// In es, this message translates to:
  /// **'Saldo'**
  String get rrBalance;

  /// No description provided for @rrDebtSince.
  ///
  /// In es, this message translates to:
  /// **'Debe desde'**
  String get rrDebtSince;

  /// No description provided for @rrDays.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{hoy} =1{1 día} other{{count} días}}'**
  String rrDays(int count);

  /// No description provided for @rrLastPayment.
  ///
  /// In es, this message translates to:
  /// **'Último pago'**
  String get rrLastPayment;

  /// No description provided for @rrNever.
  ///
  /// In es, this message translates to:
  /// **'Nunca'**
  String get rrNever;

  /// No description provided for @rrSeeOrders.
  ///
  /// In es, this message translates to:
  /// **'Ver en Pedidos'**
  String get rrSeeOrders;

  /// No description provided for @rrNobodyOwes.
  ///
  /// In es, this message translates to:
  /// **'Nadie debe: todo al corriente.'**
  String get rrNobodyOwes;

  /// No description provided for @rrCustomersCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 cliente} other{{count} clientes}}'**
  String rrCustomersCount(int count);

  /// No description provided for @rrStockExport.
  ///
  /// In es, this message translates to:
  /// **'Exportar inventario del periodo'**
  String get rrStockExport;

  /// No description provided for @rrTrendTip.
  ///
  /// In es, this message translates to:
  /// **'{day}: {now} · antes {before}'**
  String rrTrendTip(String day, String now, String before);

  /// No description provided for @rrPercent.
  ///
  /// In es, this message translates to:
  /// **'{value}%'**
  String rrPercent(String value);

  /// No description provided for @rrAgingLabel.
  ///
  /// In es, this message translates to:
  /// **'{bucket} · {customers}'**
  String rrAgingLabel(String bucket, String customers);

  /// No description provided for @auIntro.
  ///
  /// In es, this message translates to:
  /// **'Quién hizo qué, cuándo y en qué sucursal. Lo sensible aparece marcado.'**
  String get auIntro;

  /// No description provided for @auSensitiveWeek.
  ///
  /// In es, this message translates to:
  /// **'Sensibles en el periodo'**
  String get auSensitiveWeek;

  /// No description provided for @auSensitiveSub.
  ///
  /// In es, this message translates to:
  /// **'{refunds} devoluciones · {variances} diferencias de caja · {pins} PIN fallidos'**
  String auSensitiveSub(int refunds, int variances, int pins);

  /// No description provided for @auDiscounts.
  ///
  /// In es, this message translates to:
  /// **'Descuentos fuera de límite'**
  String get auDiscounts;

  /// No description provided for @auDiscountsSub.
  ///
  /// In es, this message translates to:
  /// **'Con autorización de un gerente'**
  String get auDiscountsSub;

  /// No description provided for @auRefunds.
  ///
  /// In es, this message translates to:
  /// **'Devoluciones y cancelaciones'**
  String get auRefunds;

  /// No description provided for @auRefundsSub.
  ///
  /// In es, this message translates to:
  /// **'Tickets devueltos o descartados'**
  String get auRefundsSub;

  /// No description provided for @auTotal.
  ///
  /// In es, this message translates to:
  /// **'Eventos en el periodo'**
  String get auTotal;

  /// No description provided for @auRoutineHidden.
  ///
  /// In es, this message translates to:
  /// **'{count} de rutina ocultos'**
  String auRoutineHidden(int count);

  /// No description provided for @auCategory.
  ///
  /// In es, this message translates to:
  /// **'Categoría'**
  String get auCategory;

  /// No description provided for @auCatAll.
  ///
  /// In es, this message translates to:
  /// **'Todo'**
  String get auCatAll;

  /// No description provided for @auCatSales.
  ///
  /// In es, this message translates to:
  /// **'Ventas y pedidos'**
  String get auCatSales;

  /// No description provided for @auCatCash.
  ///
  /// In es, this message translates to:
  /// **'Caja y cortes'**
  String get auCatCash;

  /// No description provided for @auCatAccess.
  ///
  /// In es, this message translates to:
  /// **'Accesos y dispositivos'**
  String get auCatAccess;

  /// No description provided for @auCatStaff.
  ///
  /// In es, this message translates to:
  /// **'Personal'**
  String get auCatStaff;

  /// No description provided for @auCatStock.
  ///
  /// In es, this message translates to:
  /// **'Inventario'**
  String get auCatStock;

  /// No description provided for @auCatSettings.
  ///
  /// In es, this message translates to:
  /// **'Configuración'**
  String get auCatSettings;

  /// No description provided for @auOnlySensitive.
  ///
  /// In es, this message translates to:
  /// **'Solo sensibles'**
  String get auOnlySensitive;

  /// No description provided for @auHideRoutine.
  ///
  /// In es, this message translates to:
  /// **'Ocultar rutina'**
  String get auHideRoutine;

  /// No description provided for @auRoutineHelp.
  ///
  /// In es, this message translates to:
  /// **'Rutina: producción capturada, merma registrada, entradas y salidas del sistema.'**
  String get auRoutineHelp;

  /// No description provided for @auSensitive.
  ///
  /// In es, this message translates to:
  /// **'Sensible'**
  String get auSensitive;

  /// No description provided for @auReview.
  ///
  /// In es, this message translates to:
  /// **'Revisar'**
  String get auReview;

  /// No description provided for @auToday.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get auToday;

  /// No description provided for @auYesterday.
  ///
  /// In es, this message translates to:
  /// **'Ayer'**
  String get auYesterday;

  /// No description provided for @auExport.
  ///
  /// In es, this message translates to:
  /// **'Exportar CSV'**
  String get auExport;

  /// No description provided for @auExported.
  ///
  /// In es, this message translates to:
  /// **'Se descargó {name}'**
  String auExported(String name);

  /// No description provided for @auWhen.
  ///
  /// In es, this message translates to:
  /// **'Fecha'**
  String get auWhen;

  /// No description provided for @auWho.
  ///
  /// In es, this message translates to:
  /// **'Quién'**
  String get auWho;

  /// No description provided for @auWhat.
  ///
  /// In es, this message translates to:
  /// **'Qué'**
  String get auWhat;

  /// No description provided for @auWhere.
  ///
  /// In es, this message translates to:
  /// **'Sucursal'**
  String get auWhere;

  /// No description provided for @auDetails.
  ///
  /// In es, this message translates to:
  /// **'Detalle'**
  String get auDetails;

  /// No description provided for @auActionName.
  ///
  /// In es, this message translates to:
  /// **'{action, select, branch_ticket_changed{Cambió el ticket de una sucursal} catalog_category_created{Categoría creada} catalog_cost_changed{Costo cambiado} catalog_product_updated{Producto modificado} customer_created{Cliente registrado} customer_updated{Cliente modificado} order_created{Pedido creado} order_updated{Pedido modificado} order_missed{Pedido no recogido} order_picked_up{Pedido entregado} order_prepaid{Anticipo de pedido} oven_branch_changed{Horno activado o desactivado} oven_fee_changed{Tarifa de horneado cambiada} oven_picked_up{Horneado entregado} oven_received{Horneado recibido} settings_receipt_changed{Cambió el ticket} stock_count_adjusted{Conteo de inventario ajustado} stock_production_entered{Producción capturada} stock_waste_recorded{Merma registrada} stock_packed{Bolsas de pan frío armadas} stock_ledger_mismatch{Diferencia en inventario} stock_transfer_mismatch{Traspaso con diferencia} stock_transfer_received{Traspaso recibido} stock_transfer_sent{Traspaso enviado} sync_quarantine_resolved{Registro de sincronización resuelto} customer_payment{Pago de cliente registrado} other{-}}'**
  String auActionName(String action);

  /// No description provided for @auField.
  ///
  /// In es, this message translates to:
  /// **'{field, select, reason{Motivo} quantity{Cantidad} folio{Ticket} totalCents{Total} amountCents{Monto} floatCents{Fondo} countedCents{Contado} expectedCents{Esperado} varianceCents{Diferencia} method{Método} kind{Tipo} note{Nota} name{Nombre} code{Clave} role{Puesto} attempts{Intentos} tag{Etiqueta} feeCents{Cobro} charged{Se cobró} producedOn{Horneado el} counted{Contado} expected{Esperado} difference{Diferencia} fields{Campos} appVersion{Versión} displayName{Nombre} fullName{Nombre completo} lines{Productos} zNumber{Corte Z} permission{Permiso} paid{Pagado} offline{Sin conexión} enabled{Activo} baseCents{Precio base} perKgCents{Precio por kg} chargedToStaff{Se cobró al empleado} design{Diseño} footer{Pie} address{Dirección} phone{Teléfono} rfc{RFC} effectiveFrom{Desde} ticket{Ticket} other{-}}'**
  String auField(String field);

  /// No description provided for @auValue.
  ///
  /// In es, this message translates to:
  /// **'{value, select, UNSOLD{No se vendió} QUALITY{Calidad} OTHER{Otro} DAMAGED{Dañado} EXPIRED{Caducado} invalid_pin{PIN incorrecto} invalid_password{Contraseña incorrecta} WRONG_CHANGE{Cambio mal dado} IN{Entrada} OUT{Salida} pin{PIN} password{Contraseña} ONE_OFF{Una vez} RECURRING{Recurrente} TILL{Caja} CASH{Efectivo} TRANSFER{Transferencia} CARD{Tarjeta} true{Sí} false{No} other{-}}'**
  String auValue(String value);

  /// No description provided for @doWithRule.
  ///
  /// In es, this message translates to:
  /// **'Productos con regla'**
  String get doWithRule;

  /// No description provided for @doOf.
  ///
  /// In es, this message translates to:
  /// **'de {total}'**
  String doOf(int total);

  /// No description provided for @doDiscountedToday.
  ///
  /// In es, this message translates to:
  /// **'Rebajados hoy en vitrina'**
  String get doDiscountedToday;

  /// No description provided for @doWasteTomorrow.
  ///
  /// In es, this message translates to:
  /// **'Pasan a merma mañana'**
  String get doWasteTomorrow;

  /// No description provided for @doWasteCost.
  ///
  /// In es, this message translates to:
  /// **'Costo estimado {amount}'**
  String doWasteCost(String amount);

  /// No description provided for @doRecovered.
  ///
  /// In es, this message translates to:
  /// **'Recuperado con rebaja (30 días)'**
  String get doRecovered;

  /// No description provided for @doRecoveredSub.
  ///
  /// In es, this message translates to:
  /// **'{units} piezas que iban a merma'**
  String doRecoveredSub(int units);

  /// No description provided for @doSearch.
  ///
  /// In es, this message translates to:
  /// **'Buscar producto…'**
  String get doSearch;

  /// No description provided for @doFilterAll.
  ///
  /// In es, this message translates to:
  /// **'Todos {count}'**
  String doFilterAll(int count);

  /// No description provided for @doFilterWith.
  ///
  /// In es, this message translates to:
  /// **'Con regla {count}'**
  String doFilterWith(int count);

  /// No description provided for @doFilterWithout.
  ///
  /// In es, this message translates to:
  /// **'Sin regla {count}'**
  String doFilterWithout(int count);

  /// No description provided for @doAllCategories.
  ///
  /// In es, this message translates to:
  /// **'Todas las categorías'**
  String get doAllCategories;

  /// No description provided for @doProduct.
  ///
  /// In es, this message translates to:
  /// **'Producto'**
  String get doProduct;

  /// No description provided for @doPrice.
  ///
  /// In es, this message translates to:
  /// **'Precio'**
  String get doPrice;

  /// No description provided for @doTimeline.
  ///
  /// In es, this message translates to:
  /// **'Día 0 → 1 → 2 → 3'**
  String get doTimeline;

  /// No description provided for @doReduced.
  ///
  /// In es, this message translates to:
  /// **'Rebajado'**
  String get doReduced;

  /// No description provided for @doNormal.
  ///
  /// In es, this message translates to:
  /// **'Normal'**
  String get doNormal;

  /// No description provided for @doWaste.
  ///
  /// In es, this message translates to:
  /// **'Merma'**
  String get doWaste;

  /// No description provided for @doAlwaysNormal.
  ///
  /// In es, this message translates to:
  /// **'Siempre a precio normal'**
  String get doAlwaysNormal;

  /// No description provided for @doNoRule.
  ///
  /// In es, this message translates to:
  /// **'Sin regla'**
  String get doNoRule;

  /// No description provided for @doDiscountShort.
  ///
  /// In es, this message translates to:
  /// **'−{percent}%'**
  String doDiscountShort(String percent);

  /// No description provided for @doDayN.
  ///
  /// In es, this message translates to:
  /// **'Día {n}'**
  String doDayN(int n);

  /// No description provided for @doTodayCol.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get doTodayCol;

  /// No description provided for @doEditor.
  ///
  /// In es, this message translates to:
  /// **'Regla para {count, plural, =1{1 producto} other{{count} productos}}'**
  String doEditor(int count);

  /// No description provided for @doEditorHint.
  ///
  /// In es, this message translates to:
  /// **'Elige productos en la lista para ponerles una regla.'**
  String get doEditorHint;

  /// No description provided for @doTemplates.
  ///
  /// In es, this message translates to:
  /// **'Plantillas'**
  String get doTemplates;

  /// No description provided for @doTemplateSweet.
  ///
  /// In es, this message translates to:
  /// **'Pan dulce · −30% día 1 · merma día 3'**
  String get doTemplateSweet;

  /// No description provided for @doTemplateBolillo.
  ///
  /// In es, this message translates to:
  /// **'Bolillo · −50% día 1 · merma día 2'**
  String get doTemplateBolillo;

  /// No description provided for @doTemplateWasteOnly.
  ///
  /// In es, this message translates to:
  /// **'Solo merma día 2'**
  String get doTemplateWasteOnly;

  /// No description provided for @doFrom.
  ///
  /// In es, this message translates to:
  /// **'Rebaja desde el día'**
  String get doFrom;

  /// No description provided for @doDiscount.
  ///
  /// In es, this message translates to:
  /// **'Descuento %'**
  String get doDiscount;

  /// No description provided for @doWasteOn.
  ///
  /// In es, this message translates to:
  /// **'Merma el día'**
  String get doWasteOn;

  /// No description provided for @doPreview.
  ///
  /// In es, this message translates to:
  /// **'Así se verá en la caja'**
  String get doPreview;

  /// No description provided for @doPreviewOf.
  ///
  /// In es, this message translates to:
  /// **'Precios de {name}.'**
  String doPreviewOf(String name);

  /// No description provided for @doApplyTo.
  ///
  /// In es, this message translates to:
  /// **'Aplicar a {count}'**
  String doApplyTo(int count);

  /// No description provided for @doClear.
  ///
  /// In es, this message translates to:
  /// **'Quitar regla'**
  String get doClear;

  /// No description provided for @doSelected.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 producto seleccionado} other{{count} productos seleccionados}}'**
  String doSelected(int count);

  /// No description provided for @doClearSelection.
  ///
  /// In es, this message translates to:
  /// **'Limpiar selección'**
  String get doClearSelection;

  /// No description provided for @syIntro.
  ///
  /// In es, this message translates to:
  /// **'Si cada caja está subiendo sus ventas al servidor, y qué hacer cuando algo no entra.'**
  String get syIntro;

  /// No description provided for @syAllGood.
  ///
  /// In es, this message translates to:
  /// **'Todo está al día'**
  String get syAllGood;

  /// No description provided for @syAllGoodSub.
  ///
  /// In es, this message translates to:
  /// **'Todas las cajas activas hablaron con el servidor en los últimos 10 minutos.'**
  String get syAllGoodSub;

  /// No description provided for @syLateTitle.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Una caja no se ha conectado} other{{count} cajas no se han conectado}}'**
  String syLateTitle(int count);

  /// No description provided for @syLateSub.
  ///
  /// In es, this message translates to:
  /// **'Lo que vendan se guarda en la tableta y se sube solo cuando vuelva el internet; nada se pierde.'**
  String get syLateSub;

  /// No description provided for @syReviewTitle.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Hay 1 registro por revisar} other{Hay {count} registros por revisar}}'**
  String syReviewTitle(int count);

  /// No description provided for @syReviewSub.
  ///
  /// In es, this message translates to:
  /// **'El servidor no pudo guardar algo que mandó una caja. Revísalo abajo.'**
  String get syReviewSub;

  /// No description provided for @syTillsUp.
  ///
  /// In es, this message translates to:
  /// **'cajas al día'**
  String get syTillsUp;

  /// No description provided for @syPendingLabel.
  ///
  /// In es, this message translates to:
  /// **'por subir'**
  String get syPendingLabel;

  /// No description provided for @syToReview.
  ///
  /// In es, this message translates to:
  /// **'por revisar'**
  String get syToReview;

  /// No description provided for @syTills.
  ///
  /// In es, this message translates to:
  /// **'Cajas'**
  String get syTills;

  /// No description provided for @syOnline.
  ///
  /// In es, this message translates to:
  /// **'En línea'**
  String get syOnline;

  /// No description provided for @syLate.
  ///
  /// In es, this message translates to:
  /// **'Atrasada'**
  String get syLate;

  /// No description provided for @syOffline.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión'**
  String get syOffline;

  /// No description provided for @syNever.
  ///
  /// In es, this message translates to:
  /// **'Nunca se conectó'**
  String get syNever;

  /// No description provided for @syLastSeen.
  ///
  /// In es, this message translates to:
  /// **'Último contacto'**
  String get syLastSeen;

  /// No description provided for @syLastPush.
  ///
  /// In es, this message translates to:
  /// **'Última subida'**
  String get syLastPush;

  /// No description provided for @syPending.
  ///
  /// In es, this message translates to:
  /// **'Pendientes'**
  String get syPending;

  /// No description provided for @syPendingUnknown.
  ///
  /// In es, this message translates to:
  /// **'sin dato'**
  String get syPendingUnknown;

  /// No description provided for @syNothing.
  ///
  /// In es, this message translates to:
  /// **'nunca'**
  String get syNothing;

  /// No description provided for @syOfflineHelp.
  ///
  /// In es, this message translates to:
  /// **'Revisa el internet de la sucursal. Lo vendido sigue guardado en la tableta.'**
  String get syOfflineHelp;

  /// No description provided for @syLateHelp.
  ///
  /// In es, this message translates to:
  /// **'Puede ser una pausa normal; si sigue así, revisa la tableta.'**
  String get syLateHelp;

  /// No description provided for @syInbox.
  ///
  /// In es, this message translates to:
  /// **'Por revisar'**
  String get syInbox;

  /// No description provided for @syInboxOpen.
  ///
  /// In es, this message translates to:
  /// **'Pendientes {count}'**
  String syInboxOpen(int count);

  /// No description provided for @syInboxResolved.
  ///
  /// In es, this message translates to:
  /// **'Resueltos {count}'**
  String syInboxResolved(int count);

  /// No description provided for @syRetry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get syRetry;

  /// No description provided for @syTechnical.
  ///
  /// In es, this message translates to:
  /// **'Ver datos técnicos'**
  String get syTechnical;

  /// No description provided for @syHideTechnical.
  ///
  /// In es, this message translates to:
  /// **'Ocultar datos técnicos'**
  String get syHideTechnical;

  /// No description provided for @sySuggestion.
  ///
  /// In es, this message translates to:
  /// **'Sugerencia:'**
  String get sySuggestion;

  /// No description provided for @syLast24.
  ///
  /// In es, this message translates to:
  /// **'Últimas 24 horas'**
  String get syLast24;

  /// No description provided for @syByHour.
  ///
  /// In es, this message translates to:
  /// **'Registros recibidos por hora'**
  String get syByHour;

  /// No description provided for @syTypeName.
  ///
  /// In es, this message translates to:
  /// **'{type, select, sale_completed{Venta} sale_refunded{Devolución} oven_received{Horneado recibido} oven_status{Estado de horneado} oven_picked_up{Horneado entregado} order_prepaid{Anticipo de pedido} stock_produced{Producción} stock_wasted{Merma} stock_production_undone{Producción deshecha} stock_counted{Conteo} stock_packed{Bolsas de pan frío} shift_opened{Apertura de turno} cash_movement{Movimiento de caja} shift_closed{Corte} audit_offline_event{Evento sin conexión} other{-}}'**
  String syTypeName(String type);

  /// No description provided for @syErrorTitle.
  ///
  /// In es, this message translates to:
  /// **'{code, select, NOT_FOUND{Se refiere a algo que ya no existe} VALIDATION_FAILED{Datos incompletos o inválidos} CONFLICT{Choca con otro registro} PERMISSION_DENIED{La persona no tenía permiso} SYNC_UNKNOWN_TYPE{La caja tiene una versión distinta} SYNC_INVALID_PAYLOAD{Datos dañados} other{No se pudo guardar}}'**
  String syErrorTitle(String code);

  /// No description provided for @syErrorHint.
  ///
  /// In es, this message translates to:
  /// **'{code, select, NOT_FOUND{Si el producto, cliente o turno se borró a propósito, márcalo como resuelto con una nota.} VALIDATION_FAILED{Anota qué pasó y márcalo como resuelto; si se repite, avísanos.} CONFLICT{Revisa que no esté duplicado y márcalo como resuelto.} PERMISSION_DENIED{Revisa los permisos de esa persona y márcalo como resuelto.} SYNC_UNKNOWN_TYPE{Actualiza la app de esa caja y márcalo como resuelto.} SYNC_INVALID_PAYLOAD{Anota qué pasó y márcalo como resuelto; si se repite, avísanos.} other{Anota qué pasó y márcalo como resuelto.}}'**
  String syErrorHint(String code);

  /// No description provided for @syRecordOf.
  ///
  /// In es, this message translates to:
  /// **'{type} de {device} · {when}'**
  String syRecordOf(String type, String device, String when);

  /// No description provided for @auPair.
  ///
  /// In es, this message translates to:
  /// **'{a} · {b}'**
  String auPair(String a, String b);

  /// No description provided for @auLabel.
  ///
  /// In es, this message translates to:
  /// **'{label}: '**
  String auLabel(String label);

  /// No description provided for @syNow.
  ///
  /// In es, this message translates to:
  /// **'hace un momento'**
  String get syNow;

  /// No description provided for @syMinutesAgo.
  ///
  /// In es, this message translates to:
  /// **'hace {n} min'**
  String syMinutesAgo(int n);

  /// No description provided for @syHoursAgo.
  ///
  /// In es, this message translates to:
  /// **'hace {n} h'**
  String syHoursAgo(int n);

  /// No description provided for @syOfTotal.
  ///
  /// In es, this message translates to:
  /// **'{a}/{b}'**
  String syOfTotal(int a, int b);

  /// No description provided for @auRange.
  ///
  /// In es, this message translates to:
  /// **'{from} – {to}'**
  String auRange(String from, String to);

  /// No description provided for @ivChangeVs.
  ///
  /// In es, this message translates to:
  /// **'{change} vs. periodo anterior'**
  String ivChangeVs(Object change);

  /// No description provided for @ivHowCountsTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Cómo se cuenta?'**
  String get ivHowCountsTitle;

  /// No description provided for @ivHowCountsBody.
  ///
  /// In es, this message translates to:
  /// **'Los conteos se hacen en la tableta: Producción → Inventario → Contar inventario. Pueden contar el dueño y los gerentes de sucursal. Aquí ves cada producto contado: lo que el sistema esperaba, lo que se contó y quién lo contó.'**
  String get ivHowCountsBody;

  /// No description provided for @ivWasteCost.
  ///
  /// In es, this message translates to:
  /// **'Costo de la merma'**
  String get ivWasteCost;

  /// No description provided for @ivWasteUnits.
  ///
  /// In es, this message translates to:
  /// **'Piezas tiradas'**
  String get ivWasteUnits;

  /// No description provided for @ivWasteShare.
  ///
  /// In es, this message translates to:
  /// **'% de lo horneado'**
  String get ivWasteShare;

  /// No description provided for @ivWasteShareNote.
  ///
  /// In es, this message translates to:
  /// **'de {count} pzas horneadas · meta: menos de 5%'**
  String ivWasteShareNote(Object count);

  /// No description provided for @ivWasteNoProduction.
  ///
  /// In es, this message translates to:
  /// **'Sin producción registrada en el periodo'**
  String get ivWasteNoProduction;

  /// No description provided for @ivUncosted.
  ///
  /// In es, this message translates to:
  /// **'Merma sin costo'**
  String get ivUncosted;

  /// No description provided for @ivUncostedNote.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Todo lo tirado tiene costo} =1{1 producto sin costo} other{{count} productos sin costo}}'**
  String ivUncostedNote(num count);

  /// No description provided for @ivByDay.
  ///
  /// In es, this message translates to:
  /// **'Merma por día'**
  String get ivByDay;

  /// No description provided for @ivByDayHint.
  ///
  /// In es, this message translates to:
  /// **'En pesos, por motivo'**
  String get ivByDayHint;

  /// No description provided for @ivByDayHintUnits.
  ///
  /// In es, this message translates to:
  /// **'En piezas, por motivo'**
  String get ivByDayHintUnits;

  /// No description provided for @ivByReason.
  ///
  /// In es, this message translates to:
  /// **'Por motivo'**
  String get ivByReason;

  /// No description provided for @ivTopWaste.
  ///
  /// In es, this message translates to:
  /// **'Productos que más se tiran'**
  String get ivTopWaste;

  /// No description provided for @ivSortCost.
  ///
  /// In es, this message translates to:
  /// **'Por costo'**
  String get ivSortCost;

  /// No description provided for @ivSortShare.
  ///
  /// In es, this message translates to:
  /// **'Por % de lo horneado'**
  String get ivSortShare;

  /// No description provided for @ivColProduct.
  ///
  /// In es, this message translates to:
  /// **'Producto'**
  String get ivColProduct;

  /// No description provided for @ivColPieces.
  ///
  /// In es, this message translates to:
  /// **'Piezas'**
  String get ivColPieces;

  /// No description provided for @ivColCost.
  ///
  /// In es, this message translates to:
  /// **'Costo'**
  String get ivColCost;

  /// No description provided for @ivColShare.
  ///
  /// In es, this message translates to:
  /// **'% de lo horneado'**
  String get ivColShare;

  /// No description provided for @ivRecords.
  ///
  /// In es, this message translates to:
  /// **'Registros'**
  String get ivRecords;

  /// No description provided for @ivAllReasons.
  ///
  /// In es, this message translates to:
  /// **'Todos'**
  String get ivAllReasons;

  /// No description provided for @ivRecordLine.
  ///
  /// In es, this message translates to:
  /// **'{reason} · {staff} · {branch}'**
  String ivRecordLine(Object branch, Object reason, Object staff);

  /// No description provided for @ivShowMore.
  ///
  /// In es, this message translates to:
  /// **'Ver {count} más'**
  String ivShowMore(Object count);

  /// No description provided for @ivNoWaste.
  ///
  /// In es, this message translates to:
  /// **'No se registró merma en este periodo.'**
  String get ivNoWaste;

  /// No description provided for @ivToday.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get ivToday;

  /// No description provided for @ivYesterday.
  ///
  /// In es, this message translates to:
  /// **'Ayer'**
  String get ivYesterday;

  /// No description provided for @ivWasteTopInsight.
  ///
  /// In es, this message translates to:
  /// **'{product} es lo que más cuesta en merma: {amount} en el periodo. Considera hornear menos o ponerle regla de pan del día anterior.'**
  String ivWasteTopInsight(Object amount, Object product);

  /// No description provided for @ivDayOldLink.
  ///
  /// In es, this message translates to:
  /// **'Reglas del día anterior'**
  String get ivDayOldLink;

  /// No description provided for @ivAccuracy.
  ///
  /// In es, this message translates to:
  /// **'Precisión del inventario'**
  String get ivAccuracy;

  /// No description provided for @ivAccuracyNote.
  ///
  /// In es, this message translates to:
  /// **'{exact} de {lines} productos contados cuadraron'**
  String ivAccuracyNote(Object exact, Object lines);

  /// No description provided for @ivNetDiff.
  ///
  /// In es, this message translates to:
  /// **'Diferencia neta'**
  String get ivNetDiff;

  /// No description provided for @ivNetDiffNote.
  ///
  /// In es, this message translates to:
  /// **'Faltaron {short} · sobraron {over} pzas'**
  String ivNetDiffNote(Object over, Object short);

  /// No description provided for @ivNetCost.
  ///
  /// In es, this message translates to:
  /// **'Impacto en pesos'**
  String get ivNetCost;

  /// No description provided for @ivNetCostNote.
  ///
  /// In es, this message translates to:
  /// **'a costo de producción'**
  String get ivNetCostNote;

  /// No description provided for @ivUncounted.
  ///
  /// In es, this message translates to:
  /// **'Sin contar en 30 días'**
  String get ivUncounted;

  /// No description provided for @ivUncountedNote.
  ///
  /// In es, this message translates to:
  /// **'con existencia y sin contar'**
  String get ivUncountedNote;

  /// No description provided for @ivProductsCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 producto} other{{count} productos}}'**
  String ivProductsCount(num count);

  /// No description provided for @ivCountsTitle.
  ///
  /// In es, this message translates to:
  /// **'Productos contados'**
  String get ivCountsTitle;

  /// No description provided for @ivFilterAll.
  ///
  /// In es, this message translates to:
  /// **'Todos {count}'**
  String ivFilterAll(Object count);

  /// No description provided for @ivFilterShort.
  ///
  /// In es, this message translates to:
  /// **'Faltantes {count}'**
  String ivFilterShort(Object count);

  /// No description provided for @ivFilterOver.
  ///
  /// In es, this message translates to:
  /// **'Sobrantes {count}'**
  String ivFilterOver(Object count);

  /// No description provided for @ivFilterExact.
  ///
  /// In es, this message translates to:
  /// **'Exactos {count}'**
  String ivFilterExact(Object count);

  /// No description provided for @ivColWhen.
  ///
  /// In es, this message translates to:
  /// **'Cuándo'**
  String get ivColWhen;

  /// No description provided for @ivColExpected.
  ///
  /// In es, this message translates to:
  /// **'Esperado'**
  String get ivColExpected;

  /// No description provided for @ivColCounted.
  ///
  /// In es, this message translates to:
  /// **'Contado'**
  String get ivColCounted;

  /// No description provided for @ivColDiff.
  ///
  /// In es, this message translates to:
  /// **'Diferencia'**
  String get ivColDiff;

  /// No description provided for @ivColPesos.
  ///
  /// In es, this message translates to:
  /// **'Pesos'**
  String get ivColPesos;

  /// No description provided for @ivColWho.
  ///
  /// In es, this message translates to:
  /// **'Quién'**
  String get ivColWho;

  /// No description provided for @ivExact.
  ///
  /// In es, this message translates to:
  /// **'Exacto'**
  String get ivExact;

  /// No description provided for @ivCountsLegend.
  ///
  /// In es, this message translates to:
  /// **'Rojo: faltó (se vendió sin cobrar, se tiró sin registrar o se perdió). Azul: sobró (producción sin registrar).'**
  String get ivCountsLegend;

  /// No description provided for @ivRepeat.
  ///
  /// In es, this message translates to:
  /// **'Fallan seguido'**
  String get ivRepeat;

  /// No description provided for @ivRepeatHint.
  ///
  /// In es, this message translates to:
  /// **'Productos con diferencia en 2 o más conteos'**
  String get ivRepeatHint;

  /// No description provided for @ivRepeatNone.
  ///
  /// In es, this message translates to:
  /// **'Ningún producto falla seguido.'**
  String get ivRepeatNone;

  /// No description provided for @ivRepeatLine.
  ///
  /// In es, this message translates to:
  /// **'{misses} de {counts} conteos'**
  String ivRepeatLine(Object counts, Object misses);

  /// No description provided for @ivUncountedNone.
  ///
  /// In es, this message translates to:
  /// **'Todo lo que tiene existencia se contó.'**
  String get ivUncountedNone;

  /// No description provided for @ivUncountedHint.
  ///
  /// In es, this message translates to:
  /// **'Tienen existencia y nadie los ha contado.'**
  String get ivUncountedHint;

  /// No description provided for @ivNoCounts.
  ///
  /// In es, this message translates to:
  /// **'No hubo conteos en este periodo.'**
  String get ivNoCounts;

  /// No description provided for @ivCostsCaptured.
  ///
  /// In es, this message translates to:
  /// **'Costos capturados'**
  String get ivCostsCaptured;

  /// No description provided for @ivCostsCapturedValue.
  ///
  /// In es, this message translates to:
  /// **'{done} de {total}'**
  String ivCostsCapturedValue(Object done, Object total);

  /// No description provided for @ivCostsCapturedNote.
  ///
  /// In es, this message translates to:
  /// **'Los que faltan salen primero, ordenados por lo que más se vende.'**
  String get ivCostsCapturedNote;

  /// No description provided for @ivAvgMargin.
  ///
  /// In es, this message translates to:
  /// **'Margen promedio'**
  String get ivAvgMargin;

  /// No description provided for @ivAvgMarginNote.
  ///
  /// In es, this message translates to:
  /// **'de lo que tiene costo'**
  String get ivAvgMarginNote;

  /// No description provided for @ivLowMargin.
  ///
  /// In es, this message translates to:
  /// **'Margen bajo'**
  String get ivLowMargin;

  /// No description provided for @ivLowMarginNote.
  ///
  /// In es, this message translates to:
  /// **'menos de 30%: revisa precio o receta'**
  String get ivLowMarginNote;

  /// No description provided for @ivFilterMissing.
  ///
  /// In es, this message translates to:
  /// **'Sin costo {count}'**
  String ivFilterMissing(Object count);

  /// No description provided for @ivFilterLow.
  ///
  /// In es, this message translates to:
  /// **'Margen bajo {count}'**
  String ivFilterLow(Object count);

  /// No description provided for @ivSearch.
  ///
  /// In es, this message translates to:
  /// **'Buscar producto'**
  String get ivSearch;

  /// No description provided for @ivAllCategories.
  ///
  /// In es, this message translates to:
  /// **'Todas las categorías'**
  String get ivAllCategories;

  /// No description provided for @ivSelected.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 seleccionada} other{{count} seleccionadas}}'**
  String ivSelected(num count);

  /// No description provided for @ivCostForAll.
  ///
  /// In es, this message translates to:
  /// **'Costo para todas'**
  String get ivCostForAll;

  /// No description provided for @ivApply.
  ///
  /// In es, this message translates to:
  /// **'Aplicar'**
  String get ivApply;

  /// No description provided for @ivClearSelection.
  ///
  /// In es, this message translates to:
  /// **'Quitar selección'**
  String get ivClearSelection;

  /// No description provided for @ivColCategory.
  ///
  /// In es, this message translates to:
  /// **'Categoría'**
  String get ivColCategory;

  /// No description provided for @ivColPrice.
  ///
  /// In es, this message translates to:
  /// **'Precio'**
  String get ivColPrice;

  /// No description provided for @ivColCostPiece.
  ///
  /// In es, this message translates to:
  /// **'Costo por pieza'**
  String get ivColCostPiece;

  /// No description provided for @ivColMargin.
  ///
  /// In es, this message translates to:
  /// **'Margen'**
  String get ivColMargin;

  /// No description provided for @ivColUpdated.
  ///
  /// In es, this message translates to:
  /// **'Actualizado'**
  String get ivColUpdated;

  /// No description provided for @ivColSold.
  ///
  /// In es, this message translates to:
  /// **'Vendidas 30 días'**
  String get ivColSold;

  /// No description provided for @ivNoCost.
  ///
  /// In es, this message translates to:
  /// **'Sin costo'**
  String get ivNoCost;

  /// No description provided for @ivCostsHelp.
  ///
  /// In es, this message translates to:
  /// **'Escribe el costo y presiona Enter: se guarda solo. Vacío = sin costo. El margen usa el precio base.'**
  String get ivCostsHelp;

  /// No description provided for @ivCostsApplied.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Costo guardado en 1 presentación} other{Costo guardado en {count} presentaciones}}'**
  String ivCostsApplied(num count);

  /// No description provided for @ivDaysAgo.
  ///
  /// In es, this message translates to:
  /// **'hace {n} d'**
  String ivDaysAgo(Object n);

  /// No description provided for @ivNoMatches.
  ///
  /// In es, this message translates to:
  /// **'Nada coincide con el filtro.'**
  String get ivNoMatches;

  /// No description provided for @ivCostInvalid.
  ///
  /// In es, this message translates to:
  /// **'Escribe un costo válido, por ejemplo 4.50'**
  String get ivCostInvalid;

  /// No description provided for @updOpen.
  ///
  /// In es, this message translates to:
  /// **'Actualizaciones de la Caja'**
  String get updOpen;

  /// No description provided for @updTitle.
  ///
  /// In es, this message translates to:
  /// **'Actualizaciones de la Caja'**
  String get updTitle;

  /// No description provided for @updHow.
  ///
  /// In es, this message translates to:
  /// **'Sube aquí la nueva versión de la Caja (archivo .apk). Cada tableta la descarga sola por Tailscale y la instala cuando no hay nadie vendiendo (sin cajero con sesión abierta, o entre 1:00 y 5:00). Luego se abre sola y vuelve al modo kiosko.'**
  String get updHow;

  /// No description provided for @updNone.
  ///
  /// In es, this message translates to:
  /// **'Aún no has subido ninguna versión.'**
  String get updNone;

  /// No description provided for @updLatest.
  ///
  /// In es, this message translates to:
  /// **'Versión que se instala: {name} ({code})'**
  String updLatest(String name, String code);

  /// No description provided for @updUpload.
  ///
  /// In es, this message translates to:
  /// **'Subir nueva versión (.apk)'**
  String get updUpload;

  /// No description provided for @updUploaded.
  ///
  /// In es, this message translates to:
  /// **'Versión subida. Las tabletas la instalarán en los próximos minutos.'**
  String get updUploaded;

  /// No description provided for @updExists.
  ///
  /// In es, this message translates to:
  /// **'Esa versión ya estaba subida. Sube una con número mayor.'**
  String get updExists;

  /// No description provided for @updNotApk.
  ///
  /// In es, this message translates to:
  /// **'El archivo no es la app de la Caja (.apk).'**
  String get updNotApk;

  /// No description provided for @updTablets.
  ///
  /// In es, this message translates to:
  /// **'Tabletas'**
  String get updTablets;

  /// No description provided for @updNoTablets.
  ///
  /// In es, this message translates to:
  /// **'No hay tabletas activas.'**
  String get updNoTablets;

  /// No description provided for @updDeviceTitle.
  ///
  /// In es, this message translates to:
  /// **'{name} · {branch}'**
  String updDeviceTitle(String name, String branch);

  /// No description provided for @updDeviceLine.
  ///
  /// In es, this message translates to:
  /// **'Versión {version} · última conexión {when}'**
  String updDeviceLine(String version, String when);

  /// No description provided for @updUpToDate.
  ///
  /// In es, this message translates to:
  /// **'Al día'**
  String get updUpToDate;

  /// No description provided for @updPending.
  ///
  /// In es, this message translates to:
  /// **'Por actualizar'**
  String get updPending;

  /// No description provided for @updDownloading.
  ///
  /// In es, this message translates to:
  /// **'Descargando…'**
  String get updDownloading;

  /// No description provided for @updWaiting.
  ///
  /// In es, this message translates to:
  /// **'Esperando a que no haya venta'**
  String get updWaiting;

  /// No description provided for @updInstalling.
  ///
  /// In es, this message translates to:
  /// **'Instalando…'**
  String get updInstalling;

  /// No description provided for @updFailed.
  ///
  /// In es, this message translates to:
  /// **'Falló: {message}'**
  String updFailed(String message);

  /// No description provided for @updVersions.
  ///
  /// In es, this message translates to:
  /// **'Versiones subidas'**
  String get updVersions;

  /// No description provided for @updVersionLine.
  ///
  /// In es, this message translates to:
  /// **'{name} ({code}) · {mb} MB'**
  String updVersionLine(String name, String code, String mb);

  /// No description provided for @updWithdraw.
  ///
  /// In es, this message translates to:
  /// **'Retirar'**
  String get updWithdraw;

  /// No description provided for @updRestore.
  ///
  /// In es, this message translates to:
  /// **'Volver a ofrecer'**
  String get updRestore;

  /// No description provided for @updWithdrawn.
  ///
  /// In es, this message translates to:
  /// **'Retirada: ya no se ofrece'**
  String get updWithdrawn;

  /// No description provided for @updWithdrawTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Retirar la versión {name}?'**
  String updWithdrawTitle(String name);

  /// No description provided for @updWithdrawMessage.
  ///
  /// In es, this message translates to:
  /// **'Las tabletas que no la tengan ya no la instalarán. Las que ya la tienen se quedan con ella (Android no permite regresar a una versión anterior).'**
  String get updWithdrawMessage;

  /// No description provided for @updCheckTooltip.
  ///
  /// In es, this message translates to:
  /// **'Actualizar la app'**
  String get updCheckTooltip;

  /// No description provided for @updCheckTitle.
  ///
  /// In es, this message translates to:
  /// **'Actualizar la app de la Caja'**
  String get updCheckTitle;

  /// No description provided for @updCheckCurrent.
  ///
  /// In es, this message translates to:
  /// **'Versión instalada: {version}'**
  String updCheckCurrent(String version);

  /// No description provided for @updCheckHow.
  ///
  /// In es, this message translates to:
  /// **'La tableta busca actualizaciones sola cada 5 minutos y las instala cuando nadie tiene sesión abierta. Este botón lo hace ahora mismo: si hay una versión nueva en el servidor, la app se cierra, se instala y se abre sola en menos de un minuto.'**
  String get updCheckHow;

  /// No description provided for @updCheckNow.
  ///
  /// In es, this message translates to:
  /// **'Buscar e instalar ahora'**
  String get updCheckNow;

  /// No description provided for @updCheckUpToDate.
  ///
  /// In es, this message translates to:
  /// **'Ya tienes la versión más reciente que hay en el servidor.'**
  String get updCheckUpToDate;

  /// No description provided for @updCheckInstalling.
  ///
  /// In es, this message translates to:
  /// **'Instalando… la app se cerrará y se abrirá sola.'**
  String get updCheckInstalling;

  /// No description provided for @updCheckFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo instalar. Revisa el detalle en Administración → Dispositivos → Actualizaciones de la Caja.'**
  String get updCheckFailed;

  /// No description provided for @updCheckError.
  ///
  /// In es, this message translates to:
  /// **'No hay conexión con el servidor. Intenta de nuevo.'**
  String get updCheckError;

  /// No description provided for @tourStepOf.
  ///
  /// In es, this message translates to:
  /// **'{header} · PASO {n} DE {total}'**
  String tourStepOf(String header, int n, int total);

  /// No description provided for @tourBack.
  ///
  /// In es, this message translates to:
  /// **'Atrás'**
  String get tourBack;

  /// No description provided for @tourNext.
  ///
  /// In es, this message translates to:
  /// **'Siguiente'**
  String get tourNext;

  /// No description provided for @tourDone.
  ///
  /// In es, this message translates to:
  /// **'Terminar'**
  String get tourDone;

  /// No description provided for @tourSkip.
  ///
  /// In es, this message translates to:
  /// **'Saltar recorrido'**
  String get tourSkip;

  /// No description provided for @tourLater.
  ///
  /// In es, this message translates to:
  /// **'Ahora no'**
  String get tourLater;

  /// No description provided for @tourWebHeader.
  ///
  /// In es, this message translates to:
  /// **'PANEL'**
  String get tourWebHeader;

  /// No description provided for @tourStockHeader.
  ///
  /// In es, this message translates to:
  /// **'INVENTARIO'**
  String get tourStockHeader;

  /// No description provided for @tourStockFilters.
  ///
  /// In es, this message translates to:
  /// **'Sucursal y periodo'**
  String get tourStockFilters;

  /// No description provided for @tourStockFiltersBody.
  ///
  /// In es, this message translates to:
  /// **'Todo lo que ves en Inventario usa estos dos filtros. Con \"Últimos 30 días\" ves más datos.'**
  String get tourStockFiltersBody;

  /// No description provided for @tourStockTabs.
  ///
  /// In es, this message translates to:
  /// **'Las pestañas'**
  String get tourStockTabs;

  /// No description provided for @tourStockTabsBody.
  ///
  /// In es, this message translates to:
  /// **'Resumen da las cifras clave; Existencias, lo que hay hoy; Movimientos, entradas y salidas; Merma, lo que se tiró; Transferencias, lo que va entre sucursales; Conteos, lo que se contó en la tableta; Costos, el costo de cada pieza.'**
  String get tourStockTabsBody;

  /// No description provided for @tourStockContent.
  ///
  /// In es, this message translates to:
  /// **'El detalle'**
  String get tourStockContent;

  /// No description provided for @tourStockContentBody.
  ///
  /// In es, this message translates to:
  /// **'Cada pestaña muestra aquí sus cifras. Donde veas los botones Excel, CSV o PDF, exportas lo que estás viendo.'**
  String get tourStockContentBody;

  /// No description provided for @tourTillHeader.
  ///
  /// In es, this message translates to:
  /// **'HOLA, {name}'**
  String tourTillHeader(String name);

  /// No description provided for @tourTillGrid.
  ///
  /// In es, this message translates to:
  /// **'Toca un producto'**
  String get tourTillGrid;

  /// No description provided for @tourTillGridBody.
  ///
  /// In es, this message translates to:
  /// **'Cada toque agrega una pieza al ticket. Mantén presionado para escribir la cantidad.'**
  String get tourTillGridBody;

  /// No description provided for @tourTillTicket.
  ///
  /// In es, this message translates to:
  /// **'El ticket'**
  String get tourTillTicket;

  /// No description provided for @tourTillTicketBody.
  ///
  /// In es, this message translates to:
  /// **'Aquí ves lo que lleva el cliente y el total.'**
  String get tourTillTicketBody;

  /// No description provided for @tourTillDiscount.
  ///
  /// In es, this message translates to:
  /// **'Descuentos'**
  String get tourTillDiscount;

  /// No description provided for @tourTillDiscountBody.
  ///
  /// In es, this message translates to:
  /// **'Si el descuento pasa de tu límite, la Caja pide que un gerente lo autorice con su PIN.'**
  String get tourTillDiscountBody;

  /// No description provided for @tourTillPay.
  ///
  /// In es, this message translates to:
  /// **'Cobrar'**
  String get tourTillPay;

  /// No description provided for @tourTillPayBody.
  ///
  /// In es, this message translates to:
  /// **'Cobra en efectivo: escribe lo que te dio el cliente, la Caja te dice el cambio y se imprime el ticket.'**
  String get tourTillPayBody;

  /// No description provided for @tourTillHelp.
  ///
  /// In es, this message translates to:
  /// **'¿Dudas?'**
  String get tourTillHelp;

  /// No description provided for @tourTillHelpBody.
  ///
  /// In es, this message translates to:
  /// **'Con este botón repites el recorrido cuando quieras.'**
  String get tourTillHelpBody;

  /// No description provided for @tourTillStart.
  ///
  /// In es, this message translates to:
  /// **'Empezar a vender'**
  String get tourTillStart;

  /// No description provided for @tillHelpTooltip.
  ///
  /// In es, this message translates to:
  /// **'Ayuda y novedades'**
  String get tillHelpTooltip;

  /// No description provided for @newsHeader.
  ///
  /// In es, this message translates to:
  /// **'NOVEDADES'**
  String get newsHeader;

  /// No description provided for @newsWelcomeLabel.
  ///
  /// In es, this message translates to:
  /// **'NOVEDADES · CAJA {version}'**
  String newsWelcomeLabel(String version);

  /// No description provided for @newsWelcomeTitle.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Hola, {name}. La Caja tiene 1 cosa nueva} other{Hola, {name}. La Caja tiene {count} cosas nuevas}}'**
  String newsWelcomeTitle(int count, String name);

  /// No description provided for @newsShowMe.
  ///
  /// In es, this message translates to:
  /// **'Ver dónde están (1 minuto)'**
  String get newsShowMe;

  /// No description provided for @newsLater.
  ///
  /// In es, this message translates to:
  /// **'Después'**
  String get newsLater;

  /// No description provided for @newsFootnote.
  ///
  /// In es, this message translates to:
  /// **'Funciona sin internet. Si eliges «Después», sale otra vez la próxima vez que entres. También está en el botón ? › Novedades.'**
  String get newsFootnote;

  /// No description provided for @newsMermaTitle.
  ///
  /// In es, this message translates to:
  /// **'Merma desde la venta'**
  String get newsMermaTitle;

  /// No description provided for @newsMermaLine.
  ///
  /// In es, this message translates to:
  /// **'Pan para un empleado o que salió mal, con su comprobante.'**
  String get newsMermaLine;

  /// No description provided for @newsMermaStep.
  ///
  /// In es, this message translates to:
  /// **'Merma, junto a Cobrar'**
  String get newsMermaStep;

  /// No description provided for @newsMermaBody.
  ///
  /// In es, this message translates to:
  /// **'Pon el pan en el ticket como siempre y toca «Merma» en lugar de Cobrar. No se cobra: descuenta el inventario y queda guardado con quién y por qué (para un empleado, salió mal, quemado, dañado).'**
  String get newsMermaBody;

  /// No description provided for @newsMermaNote.
  ///
  /// In es, this message translates to:
  /// **'Se imprime un comprobante de merma. Más de {pieces} piezas o más de {amount} pide el PIN del encargado o del dueño.'**
  String newsMermaNote(int pieces, String amount);

  /// No description provided for @newsBagsTitle.
  ///
  /// In es, this message translates to:
  /// **'Pan frío en bolsa y Bolillo'**
  String get newsBagsTitle;

  /// No description provided for @newsBagsLine.
  ///
  /// In es, this message translates to:
  /// **'Bolsa de 4 piezas a \$20 en «Pan frío». Bolillo nuevo en Salado.'**
  String get newsBagsLine;

  /// No description provided for @newsBagsStep.
  ///
  /// In es, this message translates to:
  /// **'Pan frío en bolsa'**
  String get newsBagsStep;

  /// No description provided for @newsBagsBody.
  ///
  /// In es, this message translates to:
  /// **'En la pestaña «Pan frío» está la Bolsa pan frío (4 pzas). El pan del día anterior ya solo se vende en bolsa; el número dice cuántas bolsas quedan.'**
  String get newsBagsBody;

  /// No description provided for @newsBagsNote.
  ///
  /// In es, this message translates to:
  /// **'Nuevo producto: Bolillo, en Salado. Al tocarlo eliges el precio: Cliente o Público.'**
  String get newsBagsNote;

  /// No description provided for @newsCashTitle.
  ///
  /// In es, this message translates to:
  /// **'Meter y sacar efectivo sin PIN'**
  String get newsCashTitle;

  /// No description provided for @newsCashLine.
  ///
  /// In es, this message translates to:
  /// **'Hasta {limit} por turno, con comprobante para firmar.'**
  String newsCashLine(String limit);

  /// No description provided for @newsCashStep.
  ///
  /// In es, this message translates to:
  /// **'Meter y sacar efectivo, sin PIN'**
  String get newsCashStep;

  /// No description provided for @newsCashBody.
  ///
  /// In es, this message translates to:
  /// **'En Caja usa «Meter efectivo» o «Sacar efectivo». Ya no tienes que esperar al encargado: puedes sacar hasta {limit} por turno. Se imprime un comprobante para que firme quien recibe.'**
  String newsCashBody(String limit);

  /// No description provided for @newsCashNote.
  ///
  /// In es, this message translates to:
  /// **'Retiro a caja fuerte y depósito al banco no cuentan en el límite. Si pasas del límite y no hay encargado, puedes guardarlo como «Urgente» y decir por qué.'**
  String get newsCashNote;

  /// No description provided for @newsOrdersTitle.
  ///
  /// In es, this message translates to:
  /// **'Pedidos sin internet'**
  String get newsOrdersTitle;

  /// No description provided for @newsOrdersLine.
  ///
  /// In es, this message translates to:
  /// **'Tomar y entregar pedidos aunque se caiga la conexión.'**
  String get newsOrdersLine;

  /// No description provided for @newsOrdersStep.
  ///
  /// In es, this message translates to:
  /// **'Pedidos sin internet'**
  String get newsOrdersStep;

  /// No description provided for @newsOrdersBody.
  ///
  /// In es, this message translates to:
  /// **'Si se va el internet, en Pedidos sigues dando de alta clientes, tomando pedidos y entregándolos. Todo se sube solo cuando regresa la conexión.'**
  String get newsOrdersBody;

  /// No description provided for @newsOrdersNote.
  ///
  /// In es, this message translates to:
  /// **'La tableta guarda los pedidos de la sucursal cada vez que tiene internet, así los encuentras aunque se caiga la conexión.'**
  String get newsOrdersNote;

  /// No description provided for @helpMenuNews.
  ///
  /// In es, this message translates to:
  /// **'Novedades · Caja {version}'**
  String helpMenuNews(String version);

  /// No description provided for @helpMenuNewsDetail.
  ///
  /// In es, this message translates to:
  /// **'Merma, pan frío en bolsa, efectivo sin PIN y más'**
  String get helpMenuNewsDetail;

  /// No description provided for @helpMenuNewsCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 nueva} other{{count} nuevas}}'**
  String helpMenuNewsCount(int count);

  /// No description provided for @helpMenuNewsSeen.
  ///
  /// In es, this message translates to:
  /// **'Ya las viste'**
  String get helpMenuNewsSeen;

  /// No description provided for @helpMenuSale.
  ///
  /// In es, this message translates to:
  /// **'Recorrido de la venta'**
  String get helpMenuSale;

  /// No description provided for @helpMenuSaleDetail.
  ///
  /// In es, this message translates to:
  /// **'Cómo vender, paso a paso'**
  String get helpMenuSaleDetail;

  /// No description provided for @staffNewsColumn.
  ///
  /// In es, this message translates to:
  /// **'Novedades {version}'**
  String staffNewsColumn(String version);

  /// No description provided for @staffNewsSeen.
  ///
  /// In es, this message translates to:
  /// **'Visto {date}'**
  String staffNewsSeen(String date);

  /// No description provided for @staffNewsSeenPlain.
  ///
  /// In es, this message translates to:
  /// **'Visto'**
  String get staffNewsSeenPlain;

  /// No description provided for @staffNewsPending.
  ///
  /// In es, this message translates to:
  /// **'Pendiente'**
  String get staffNewsPending;

  /// No description provided for @staffNewsNotApplicable.
  ///
  /// In es, this message translates to:
  /// **'No aplica'**
  String get staffNewsNotApplicable;

  /// No description provided for @staffNewsSummary.
  ///
  /// In es, this message translates to:
  /// **'{seen} de {total} personas ya vieron lo nuevo'**
  String staffNewsSummary(int seen, int total);

  /// No description provided for @staffNewsHint.
  ///
  /// In es, this message translates to:
  /// **'Cada quien ve solo lo que su puesto puede usar. Quien dijo «Después» lo ve otra vez al entrar.'**
  String get staffNewsHint;

  /// No description provided for @profileMenu.
  ///
  /// In es, this message translates to:
  /// **'Tu perfil y ayuda'**
  String get profileMenu;

  /// No description provided for @helpTourPanel.
  ///
  /// In es, this message translates to:
  /// **'Recorrido del panel'**
  String get helpTourPanel;

  /// No description provided for @helpTourStockMenu.
  ///
  /// In es, this message translates to:
  /// **'Recorrido de Inventario'**
  String get helpTourStockMenu;

  /// No description provided for @tourNavReports.
  ///
  /// In es, this message translates to:
  /// **'Lo más importante: cómo va el negocio. Ventas, ticket promedio, margen y lo más vendido, por periodo y sucursal; exporta a Excel o PDF.'**
  String get tourNavReports;

  /// No description provided for @tourNavSales.
  ///
  /// In es, this message translates to:
  /// **'Cada venta con su folio, cajero y forma de pago. Busca por folio y abre una para ver su detalle o sus devoluciones.'**
  String get tourNavSales;

  /// No description provided for @tourNavShifts.
  ///
  /// In es, this message translates to:
  /// **'Las aperturas y cortes de caja: lo esperado contra lo contado y las diferencias de cada cajero.'**
  String get tourNavShifts;

  /// No description provided for @tourNavOrders.
  ///
  /// In es, this message translates to:
  /// **'Los pedidos por encargo: qué se entrega, cuándo y cuánto falta por cobrar.'**
  String get tourNavOrders;

  /// No description provided for @tourNavStock.
  ///
  /// In es, this message translates to:
  /// **'Lo que hay en cada sucursal, la merma, las transferencias, los conteos y los costos. Tiene su propio recorrido al entrar.'**
  String get tourNavStock;

  /// No description provided for @tourNavCatalog.
  ///
  /// In es, this message translates to:
  /// **'Productos, presentaciones, precios y costos. Lo que cambias aquí llega solo a las tabletas.'**
  String get tourNavCatalog;

  /// No description provided for @tourNavDayOld.
  ///
  /// In es, this message translates to:
  /// **'Cómo baja el precio del pan de días anteriores hasta volverse merma, y cuánto se vendió así.'**
  String get tourNavDayOld;

  /// No description provided for @tourNavOven.
  ///
  /// In es, this message translates to:
  /// **'El servicio de horno para clientes: qué sucursales reciben platillos y cuánto se cobra (base más precio por kilo).'**
  String get tourNavOven;

  /// No description provided for @tourNavBranches.
  ///
  /// In es, this message translates to:
  /// **'Tus sucursales con su dirección y teléfono, que salen en el ticket.'**
  String get tourNavBranches;

  /// No description provided for @tourNavStaff.
  ///
  /// In es, this message translates to:
  /// **'Cada persona, su puesto y su PIN de la tableta. El puesto decide qué puede hacer.'**
  String get tourNavStaff;

  /// No description provided for @tourNavDevices.
  ///
  /// In es, this message translates to:
  /// **'Da de alta tabletas con un código, ve qué versión tiene cada una y sube las actualizaciones de la Caja.'**
  String get tourNavDevices;

  /// No description provided for @tourNavAudit.
  ///
  /// In es, this message translates to:
  /// **'Quién hizo qué y cuándo: descuentos, devoluciones, cambios de precio y más.'**
  String get tourNavAudit;

  /// No description provided for @tourNavTicket.
  ///
  /// In es, this message translates to:
  /// **'Nombre, datos fiscales, logo y mensaje que salen en el ticket impreso.'**
  String get tourNavTicket;

  /// No description provided for @tourNavSync.
  ///
  /// In es, this message translates to:
  /// **'¿Está todo en el servidor? Una tarjeta por tableta y lo que el servidor no pudo guardar.'**
  String get tourNavSync;

  /// No description provided for @tourProfile.
  ///
  /// In es, this message translates to:
  /// **'Tu perfil'**
  String get tourProfile;

  /// No description provided for @tourProfileBody.
  ///
  /// In es, this message translates to:
  /// **'Tócalo para repetir este recorrido o el de Inventario, o para cerrar sesión.'**
  String get tourProfileBody;

  /// No description provided for @licenseTills.
  ///
  /// In es, this message translates to:
  /// **'Cajas: {used} de {total}'**
  String licenseTills(int used, int total);

  /// No description provided for @licenseTillsUnlimited.
  ///
  /// In es, this message translates to:
  /// **'Cajas: {used}'**
  String licenseTillsUnlimited(int used);

  /// No description provided for @licensePhones.
  ///
  /// In es, this message translates to:
  /// **'Celulares de producción: {used} de {total}'**
  String licensePhones(int used, int total);

  /// No description provided for @licensePhonesUnlimited.
  ///
  /// In es, this message translates to:
  /// **'Celulares de producción: {used} (sin límite)'**
  String licensePhonesUnlimited(int used);

  /// No description provided for @licenseCustomer.
  ///
  /// In es, this message translates to:
  /// **'Licencia de {customer}'**
  String licenseCustomer(String customer);

  /// No description provided for @licenseMissing.
  ///
  /// In es, this message translates to:
  /// **'Sin licencia válida: solo se permite 1 caja. Contacta a tu proveedor.'**
  String get licenseMissing;

  /// No description provided for @licenseTillsFull.
  ///
  /// In es, this message translates to:
  /// **'Ya usas todas las cajas de tu licencia. Para agregar otra, revoca una que ya no uses o contacta a tu proveedor.'**
  String get licenseTillsFull;

  /// No description provided for @licenseLimitTill.
  ///
  /// In es, this message translates to:
  /// **'Tu licencia no permite más cajas. Revoca una que ya no uses o contacta a tu proveedor.'**
  String get licenseLimitTill;

  /// No description provided for @licenseLimitPhone.
  ///
  /// In es, this message translates to:
  /// **'Tu licencia no permite más celulares de producción.'**
  String get licenseLimitPhone;

  /// No description provided for @enrollmentLicenseLimit.
  ///
  /// In es, this message translates to:
  /// **'La licencia de este servidor ya no tiene lugar para otro dispositivo de este tipo. Pide al administrador que revise Dispositivos.'**
  String get enrollmentLicenseLimit;

  /// No description provided for @dlTitle.
  ///
  /// In es, this message translates to:
  /// **'Descargar Cowbread POS'**
  String get dlTitle;

  /// No description provided for @dlVersion.
  ///
  /// In es, this message translates to:
  /// **'Versión {version}'**
  String dlVersion(String version);

  /// No description provided for @dlNone.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay una versión para descargar. El administrador la sube en Dispositivos.'**
  String get dlNone;

  /// No description provided for @dlError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo consultar la versión. Revisa la conexión.'**
  String get dlError;

  /// No description provided for @dlButton.
  ///
  /// In es, this message translates to:
  /// **'Descargar la app'**
  String get dlButton;

  /// No description provided for @dlScan.
  ///
  /// In es, this message translates to:
  /// **'¿Desde otro dispositivo? Escanea este código con su cámara:'**
  String get dlScan;

  /// No description provided for @dlStepsTitle.
  ///
  /// In es, this message translates to:
  /// **'Cómo instalarla'**
  String get dlStepsTitle;

  /// No description provided for @dlStep1.
  ///
  /// In es, this message translates to:
  /// **'Descarga el archivo desde esta página y ábrelo. Si Android lo pide, permite instalar apps de este origen.'**
  String get dlStep1;

  /// No description provided for @dlStep2.
  ///
  /// In es, this message translates to:
  /// **'Toca Instalar y abre Cowbread POS.'**
  String get dlStep2;

  /// No description provided for @dlStep3.
  ///
  /// In es, this message translates to:
  /// **'Pide al administrador un código en Dispositivos: de caja (sin kiosco) o de celular de producción.'**
  String get dlStep3;

  /// No description provided for @dlStep4.
  ///
  /// In es, this message translates to:
  /// **'Escribe el código en la app. Cada persona entra con su PIN. En una caja, el dueño activa el modo kiosco desde la app.'**
  String get dlStep4;

  /// No description provided for @dlKioskNote.
  ///
  /// In es, this message translates to:
  /// **'El kiosco se activa desde la app al final, por eso Tailscale va primero: con el kiosco puesto ya no se puede instalar.'**
  String get dlKioskNote;

  /// No description provided for @devicesDownload.
  ///
  /// In es, this message translates to:
  /// **'Descargar app'**
  String get devicesDownload;

  /// No description provided for @kioskQrOption.
  ///
  /// In es, this message translates to:
  /// **'Con modo kiosco (QR)'**
  String get kioskQrOption;

  /// No description provided for @kioskQrOptionHint.
  ///
  /// In es, this message translates to:
  /// **'En prueba: solo para una tableta reseteada de fábrica que llegue al servidor sin Tailscale. Por ahora deja esta opción sin marcar: instala Tailscale y la app (página Descargar app) y usa el código de 8 letras.'**
  String get kioskQrOptionHint;

  /// No description provided for @devicePhoneHint.
  ///
  /// In es, this message translates to:
  /// **'Para el celular de un panadero: sin kiosco y solo producción. Se descarga en /descargar y se da de alta con el código.'**
  String get devicePhoneHint;

  /// No description provided for @kioskQrTitle.
  ///
  /// In es, this message translates to:
  /// **'QR de kiosco para {name}'**
  String kioskQrTitle(String name);

  /// No description provided for @kioskQrExpires.
  ///
  /// In es, this message translates to:
  /// **'Válido hasta {time}, para una sola tableta.'**
  String kioskQrExpires(String time);

  /// No description provided for @kioskQrStep1.
  ///
  /// In es, this message translates to:
  /// **'Resetea la tableta de fábrica (o usa una nueva) y enciéndela.'**
  String get kioskQrStep1;

  /// No description provided for @kioskQrStep2.
  ///
  /// In es, this message translates to:
  /// **'En la primera pantalla de bienvenida, toca 6 veces en el mismo lugar: se abre la cámara.'**
  String get kioskQrStep2;

  /// No description provided for @kioskQrStep3.
  ///
  /// In es, this message translates to:
  /// **'Escanea este código. La tableta se conecta, descarga Cowbread POS y la deja como administradora del equipo.'**
  String get kioskQrStep3;

  /// No description provided for @kioskQrStep4.
  ///
  /// In es, this message translates to:
  /// **'Al terminar, la app se da de alta sola y queda en modo kiosco. Cada persona entra con su PIN.'**
  String get kioskQrStep4;

  /// No description provided for @kioskQrWarning.
  ///
  /// In es, this message translates to:
  /// **'Resetear de fábrica borra todo lo que tenga la tableta.'**
  String get kioskQrWarning;

  /// No description provided for @kioskQrWifi.
  ///
  /// In es, this message translates to:
  /// **'Red Wi-Fi (opcional)'**
  String get kioskQrWifi;

  /// No description provided for @kioskQrWifiPassword.
  ///
  /// In es, this message translates to:
  /// **'Contraseña del Wi-Fi'**
  String get kioskQrWifiPassword;

  /// No description provided for @kioskQrServer.
  ///
  /// In es, this message translates to:
  /// **'Dirección del servidor'**
  String get kioskQrServer;

  /// No description provided for @kioskQrServerHint.
  ///
  /// In es, this message translates to:
  /// **'La tableta nueva debe poder abrir esta dirección desde su Wi-Fi, sin Tailscale: por ejemplo, la de la laptop en la red de la panadería.'**
  String get kioskQrServerHint;

  /// No description provided for @dlStepTailscale.
  ///
  /// In es, this message translates to:
  /// **'Primero instala Tailscale desde la Play Store, entra con la cuenta de la panadería y activa «VPN siempre activa» en Ajustes → Red → VPN. Sin Tailscale la app no llega al servidor.'**
  String get dlStepTailscale;

  /// No description provided for @deviceTillHint.
  ///
  /// In es, this message translates to:
  /// **'Orden en la tableta: 1) Tailscale, 2) la app desde «Descargar app», 3) este código, 4) el dueño activa el kiosco desde la app.'**
  String get deviceTillHint;

  /// No description provided for @staffPasswordConfirm.
  ///
  /// In es, this message translates to:
  /// **'Confirmar contraseña'**
  String get staffPasswordConfirm;

  /// No description provided for @staffPasswordMismatch.
  ///
  /// In es, this message translates to:
  /// **'Las contraseñas no coinciden'**
  String get staffPasswordMismatch;

  /// No description provided for @showPassword.
  ///
  /// In es, this message translates to:
  /// **'Mostrar contraseña'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In es, this message translates to:
  /// **'Ocultar contraseña'**
  String get hidePassword;

  /// No description provided for @rpAheadOfNormal.
  ///
  /// In es, this message translates to:
  /// **'Vas {pct}% arriba de un {weekday} normal a esta hora'**
  String rpAheadOfNormal(int pct, String weekday);

  /// No description provided for @rpBehindOfNormal.
  ///
  /// In es, this message translates to:
  /// **'Vas {pct}% abajo de un {weekday} normal a esta hora'**
  String rpBehindOfNormal(int pct, String weekday);

  /// No description provided for @rpLikeNormal.
  ///
  /// In es, this message translates to:
  /// **'Vas igual que un {weekday} normal a esta hora'**
  String rpLikeNormal(String weekday);

  /// No description provided for @rpClosedAhead.
  ///
  /// In es, this message translates to:
  /// **'Cerró {pct}% arriba de un {weekday} normal'**
  String rpClosedAhead(int pct, String weekday);

  /// No description provided for @rpClosedBehind.
  ///
  /// In es, this message translates to:
  /// **'Cerró {pct}% abajo de un {weekday} normal'**
  String rpClosedBehind(int pct, String weekday);

  /// No description provided for @rpClosedLike.
  ///
  /// In es, this message translates to:
  /// **'Cerró igual que un {weekday} normal'**
  String rpClosedLike(String weekday);

  /// No description provided for @rpNormalRange.
  ///
  /// In es, this message translates to:
  /// **'Rango de las últimas 4 semanas'**
  String get rpNormalRange;

  /// No description provided for @rpEstimatedClose.
  ///
  /// In es, this message translates to:
  /// **'Estimado al cierre'**
  String get rpEstimatedClose;

  /// No description provided for @rpEstimatedCloseLabel.
  ///
  /// In es, this message translates to:
  /// **'Cierre estimado'**
  String get rpEstimatedCloseLabel;

  /// No description provided for @rpNowAt.
  ///
  /// In es, this message translates to:
  /// **'ahora {time}'**
  String rpNowAt(String time);

  /// No description provided for @rpTipAt.
  ///
  /// In es, this message translates to:
  /// **'A las {hour}:00'**
  String rpTipAt(int hour);

  /// No description provided for @rpTipToday.
  ///
  /// In es, this message translates to:
  /// **'Hoy {amount}'**
  String rpTipToday(String amount);

  /// No description provided for @rpTipNormal.
  ///
  /// In es, this message translates to:
  /// **'Normal {amount}'**
  String rpTipNormal(String amount);

  /// No description provided for @rpMiniBars.
  ///
  /// In es, this message translates to:
  /// **'El mismo día de las últimas 8 semanas y hoy, a la misma hora'**
  String get rpMiniBars;

  /// No description provided for @rpLastWeekEmpty.
  ///
  /// In es, this message translates to:
  /// **'{weekday} pasado sin ventas'**
  String rpLastWeekEmpty(String weekday);

  /// No description provided for @rpLastWeekWas.
  ///
  /// In es, this message translates to:
  /// **'{weekday} pasado: {value}'**
  String rpLastWeekWas(String weekday, String value);

  /// No description provided for @rpNormalWas.
  ///
  /// In es, this message translates to:
  /// **'normal: {value}'**
  String rpNormalWas(String value);

  /// No description provided for @rpFirstWeek.
  ///
  /// In es, this message translates to:
  /// **'primera semana, sin comparación'**
  String get rpFirstWeek;

  /// No description provided for @rpNoSalesYet.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay ventas hoy. Un {weekday} normal a esta hora lleva {amount}.'**
  String rpNoSalesYet(String weekday, String amount);

  /// No description provided for @rpNoSalesDay.
  ///
  /// In es, this message translates to:
  /// **'Este día no tuvo ventas.'**
  String get rpNoSalesDay;

  /// No description provided for @rpSyncHint.
  ///
  /// In es, this message translates to:
  /// **'¿Las tabletas ya vendieron? Revisa que estén conectadas: las ventas que no se han enviado no aparecen aquí.'**
  String get rpSyncHint;

  /// No description provided for @rpFirstWeekNote.
  ///
  /// In es, this message translates to:
  /// **'Primer {weekday} con ventas: las comparaciones empiezan el {date}.'**
  String rpFirstWeekNote(String weekday, String date);

  /// No description provided for @rpEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay ventas para comparar'**
  String get rpEmptyTitle;

  /// No description provided for @rpEmptyBody.
  ///
  /// In es, this message translates to:
  /// **'Se necesita al menos un {weekday} con ventas para saber cómo es un día normal. Cuando haya ventas, aquí verás cómo va el día hora por hora.'**
  String rpEmptyBody(String weekday);

  /// No description provided for @rpHeatEmpty.
  ///
  /// In es, this message translates to:
  /// **'Aparece cuando haya una semana de ventas.'**
  String get rpHeatEmpty;

  /// No description provided for @navTillReports.
  ///
  /// In es, this message translates to:
  /// **'Reportes'**
  String get navTillReports;

  /// No description provided for @trTabProducts.
  ///
  /// In es, this message translates to:
  /// **'Ventas por producto'**
  String get trTabProducts;

  /// No description provided for @trPickDate.
  ///
  /// In es, this message translates to:
  /// **'Elegir fecha'**
  String get trPickDate;

  /// No description provided for @trPrint.
  ///
  /// In es, this message translates to:
  /// **'Imprimir resumen'**
  String get trPrint;

  /// No description provided for @trPrinted.
  ///
  /// In es, this message translates to:
  /// **'Resumen impreso.'**
  String get trPrinted;

  /// No description provided for @trTicketTitle.
  ///
  /// In es, this message translates to:
  /// **'RESUMEN'**
  String get trTicketTitle;

  /// No description provided for @trSold.
  ///
  /// In es, this message translates to:
  /// **'VENDIDO'**
  String get trSold;

  /// No description provided for @trPieces.
  ///
  /// In es, this message translates to:
  /// **'Piezas'**
  String get trPieces;

  /// No description provided for @trByShift.
  ///
  /// In es, this message translates to:
  /// **'POR TURNO'**
  String get trByShift;

  /// No description provided for @trTopProducts.
  ///
  /// In es, this message translates to:
  /// **'LO MÁS VENDIDO'**
  String get trTopProducts;

  /// No description provided for @trRefunds.
  ///
  /// In es, this message translates to:
  /// **'Devoluciones'**
  String get trRefunds;

  /// No description provided for @trShiftOpen.
  ///
  /// In es, this message translates to:
  /// **'abierto'**
  String get trShiftOpen;

  /// No description provided for @trBalanced.
  ///
  /// In es, this message translates to:
  /// **'cuadró'**
  String get trBalanced;

  /// No description provided for @trCashNow.
  ///
  /// In es, this message translates to:
  /// **'Caja ahora'**
  String get trCashNow;

  /// No description provided for @trNoOpenShift.
  ///
  /// In es, this message translates to:
  /// **'No hay turno abierto en esta sucursal.'**
  String get trNoOpenShift;

  /// No description provided for @trShiftSales.
  ///
  /// In es, this message translates to:
  /// **'Ventas del turno'**
  String get trShiftSales;

  /// No description provided for @trFloat.
  ///
  /// In es, this message translates to:
  /// **'Fondo'**
  String get trFloat;

  /// No description provided for @trExpected.
  ///
  /// In es, this message translates to:
  /// **'Debe haber'**
  String get trExpected;

  /// No description provided for @trPrintedBy.
  ///
  /// In es, this message translates to:
  /// **'Impreso por {name} · {at}'**
  String trPrintedBy(String name, String at);

  /// No description provided for @trShort.
  ///
  /// In es, this message translates to:
  /// **'faltó {amount}'**
  String trShort(String amount);

  /// No description provided for @trOver.
  ///
  /// In es, this message translates to:
  /// **'sobró {amount}'**
  String trOver(String amount);

  /// No description provided for @trShiftSince.
  ///
  /// In es, this message translates to:
  /// **'{till} · {name} · desde {time}'**
  String trShiftSince(String till, String name, String time);

  /// No description provided for @trShiftsToReview.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 turno con diferencia por revisar} other{{count} turnos con diferencia por revisar}}'**
  String trShiftsToReview(int count);

  /// No description provided for @lrNoOpenShift.
  ///
  /// In es, this message translates to:
  /// **'No hay turno abierto en esta tableta.'**
  String get lrNoOpenShift;

  /// No description provided for @lrShiftSince.
  ///
  /// In es, this message translates to:
  /// **'{name} · desde {time}'**
  String lrShiftSince(String name, String time);

  /// No description provided for @lrReviewedBy.
  ///
  /// In es, this message translates to:
  /// **'Revisado por {name}'**
  String lrReviewedBy(String name);

  /// No description provided for @trShiftWho.
  ///
  /// In es, this message translates to:
  /// **'{name} · {till}'**
  String trShiftWho(String name, String till);

  /// No description provided for @trShiftWhen.
  ///
  /// In es, this message translates to:
  /// **'{day} · {from}–{to}'**
  String trShiftWhen(String day, String from, String to);

  /// No description provided for @adminFilters.
  ///
  /// In es, this message translates to:
  /// **'Filtros'**
  String get adminFilters;

  /// No description provided for @adminFiltersClear.
  ///
  /// In es, this message translates to:
  /// **'Quitar todos'**
  String get adminFiltersClear;

  /// No description provided for @adminFiltersDone.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get adminFiltersDone;

  /// No description provided for @navMore.
  ///
  /// In es, this message translates to:
  /// **'Más'**
  String get navMore;

  /// No description provided for @navMoreTitle.
  ///
  /// In es, this message translates to:
  /// **'Más secciones'**
  String get navMoreTitle;

  /// No description provided for @salesFilterPeriod.
  ///
  /// In es, this message translates to:
  /// **'Periodo'**
  String get salesFilterPeriod;

  /// No description provided for @salesFilterStatus.
  ///
  /// In es, this message translates to:
  /// **'Estado'**
  String get salesFilterStatus;

  /// No description provided for @wasteReasonEmployee.
  ///
  /// In es, this message translates to:
  /// **'Para empleado'**
  String get wasteReasonEmployee;

  /// No description provided for @wasteReasonDefective.
  ///
  /// In es, this message translates to:
  /// **'Salió mal'**
  String get wasteReasonDefective;

  /// No description provided for @invReasonEmployeeHint.
  ///
  /// In es, this message translates to:
  /// **'Pan que se le da a un empleado'**
  String get invReasonEmployeeHint;

  /// No description provided for @invReasonDefectiveHint.
  ///
  /// In es, this message translates to:
  /// **'Crudo, deforme, mala masa'**
  String get invReasonDefectiveHint;

  /// No description provided for @mermaButton.
  ///
  /// In es, this message translates to:
  /// **'Merma'**
  String get mermaButton;

  /// No description provided for @mermaTitle.
  ///
  /// In es, this message translates to:
  /// **'Registrar merma'**
  String get mermaTitle;

  /// No description provided for @mermaSubtitle.
  ///
  /// In es, this message translates to:
  /// **'No se cobra. Descuenta inventario y queda guardado con quién y por qué.'**
  String get mermaSubtitle;

  /// No description provided for @mermaWhy.
  ///
  /// In es, this message translates to:
  /// **'¿Por qué?'**
  String get mermaWhy;

  /// No description provided for @mermaWho.
  ///
  /// In es, this message translates to:
  /// **'¿Para quién?'**
  String get mermaWho;

  /// No description provided for @mermaOther.
  ///
  /// In es, this message translates to:
  /// **'Otra persona…'**
  String get mermaOther;

  /// No description provided for @mermaOtherName.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la persona'**
  String get mermaOtherName;

  /// No description provided for @mermaNote.
  ///
  /// In es, this message translates to:
  /// **'Nota (opcional)'**
  String get mermaNote;

  /// No description provided for @mermaNoteHint.
  ///
  /// In es, this message translates to:
  /// **'Ej. lo autorizó el dueño'**
  String get mermaNoteHint;

  /// No description provided for @mermaLines.
  ///
  /// In es, this message translates to:
  /// **'Pan elegido'**
  String get mermaLines;

  /// No description provided for @mermaValue.
  ///
  /// In es, this message translates to:
  /// **'Valor a precio de venta'**
  String get mermaValue;

  /// No description provided for @mermaCharged.
  ///
  /// In es, this message translates to:
  /// **'Se cobra: \$0.00 · No entra a la caja'**
  String get mermaCharged;

  /// No description provided for @mermaPrint.
  ///
  /// In es, this message translates to:
  /// **'Imprimir comprobante'**
  String get mermaPrint;

  /// No description provided for @mermaSave.
  ///
  /// In es, this message translates to:
  /// **'Registrar merma'**
  String get mermaSave;

  /// No description provided for @mermaBack.
  ///
  /// In es, this message translates to:
  /// **'Volver a la venta'**
  String get mermaBack;

  /// No description provided for @mermaBigHint.
  ///
  /// In es, this message translates to:
  /// **'Más de {pieces} piezas o más de {amount} pide el PIN del gerente o del dueño.'**
  String mermaBigHint(int pieces, String amount);

  /// No description provided for @mermaOffline.
  ///
  /// In es, this message translates to:
  /// **'Funciona sin internet: se sube sola cuando regresa la conexión.'**
  String get mermaOffline;

  /// No description provided for @mermaPickReason.
  ///
  /// In es, this message translates to:
  /// **'Elige por qué'**
  String get mermaPickReason;

  /// No description provided for @mermaPickWho.
  ///
  /// In es, this message translates to:
  /// **'Elige para quién'**
  String get mermaPickWho;

  /// No description provided for @mermaSaved.
  ///
  /// In es, this message translates to:
  /// **'Merma registrada · {folio}'**
  String mermaSaved(String folio);

  /// No description provided for @mermaPrintFailed.
  ///
  /// In es, this message translates to:
  /// **'Merma registrada · {folio}. No se pudo imprimir el comprobante.'**
  String mermaPrintFailed(String folio);

  /// No description provided for @mermaSlipTitle.
  ///
  /// In es, this message translates to:
  /// **'COMPROBANTE DE MERMA'**
  String get mermaSlipTitle;

  /// No description provided for @mermaSlipNotSale.
  ///
  /// In es, this message translates to:
  /// **'NO ES VENTA · \$0.00'**
  String get mermaSlipNotSale;

  /// No description provided for @mermaSlipFolio.
  ///
  /// In es, this message translates to:
  /// **'Folio: {folio}'**
  String mermaSlipFolio(String folio);

  /// No description provided for @mermaSlipBy.
  ///
  /// In es, this message translates to:
  /// **'Registró: {name}'**
  String mermaSlipBy(String name);

  /// No description provided for @mermaSlipReason.
  ///
  /// In es, this message translates to:
  /// **'Motivo: {reason}'**
  String mermaSlipReason(String reason);

  /// No description provided for @mermaSlipTo.
  ///
  /// In es, this message translates to:
  /// **'Entregado a: {name}'**
  String mermaSlipTo(String name);

  /// No description provided for @mermaSlipNote.
  ///
  /// In es, this message translates to:
  /// **'Nota: {note}'**
  String mermaSlipNote(String note);

  /// No description provided for @mermaSlipApproved.
  ///
  /// In es, this message translates to:
  /// **'Autorizó: {name}'**
  String mermaSlipApproved(String name);

  /// No description provided for @mermaSlipHeader.
  ///
  /// In es, this message translates to:
  /// **'CANT PRODUCTO'**
  String get mermaSlipHeader;

  /// No description provided for @mermaSlipValueCol.
  ///
  /// In es, this message translates to:
  /// **'VALOR'**
  String get mermaSlipValueCol;

  /// No description provided for @mermaSlipPieces.
  ///
  /// In es, this message translates to:
  /// **'Piezas'**
  String get mermaSlipPieces;

  /// No description provided for @mermaSlipValue.
  ///
  /// In es, this message translates to:
  /// **'Valor de venta'**
  String get mermaSlipValue;

  /// No description provided for @mermaSlipCharged.
  ///
  /// In es, this message translates to:
  /// **'COBRADO'**
  String get mermaSlipCharged;

  /// No description provided for @mermaSlipSignature.
  ///
  /// In es, this message translates to:
  /// **'Firma de quien recibe'**
  String get mermaSlipSignature;

  /// No description provided for @mermaSlipAuthorized.
  ///
  /// In es, this message translates to:
  /// **'Autorizó'**
  String get mermaSlipAuthorized;

  /// No description provided for @rpWaste.
  ///
  /// In es, this message translates to:
  /// **'Merma'**
  String get rpWaste;

  /// No description provided for @rpWasteNone.
  ///
  /// In es, this message translates to:
  /// **'No hay merma en estas fechas.'**
  String get rpWasteNone;

  /// No description provided for @rpWasteEmployees.
  ///
  /// In es, this message translates to:
  /// **'Pan para empleados'**
  String get rpWasteEmployees;

  /// No description provided for @rpWasteTimes.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 vez} other{{count} veces}} · {pieces} pzas'**
  String rpWasteTimes(int count, int pieces);

  /// No description provided for @rpWastePieces.
  ///
  /// In es, this message translates to:
  /// **'{pieces} pzas'**
  String rpWastePieces(int pieces);

  /// No description provided for @ivWasteByPerson.
  ///
  /// In es, this message translates to:
  /// **'Pan para empleados, por persona'**
  String get ivWasteByPerson;

  /// No description provided for @ivWasteByPersonHint.
  ///
  /// In es, this message translates to:
  /// **'Valor a precio de venta; costo solo si el producto lo tiene capturado.'**
  String get ivWasteByPersonHint;

  /// No description provided for @ivWastePerson.
  ///
  /// In es, this message translates to:
  /// **'Empleado'**
  String get ivWastePerson;

  /// No description provided for @ivWasteTimes.
  ///
  /// In es, this message translates to:
  /// **'Veces'**
  String get ivWasteTimes;

  /// No description provided for @ivWasteValue.
  ///
  /// In es, this message translates to:
  /// **'Valor de venta'**
  String get ivWasteValue;

  /// No description provided for @ivWasteRecordedBy.
  ///
  /// In es, this message translates to:
  /// **'Lo registró'**
  String get ivWasteRecordedBy;

  /// No description provided for @ivWastePiecesCol.
  ///
  /// In es, this message translates to:
  /// **'Piezas'**
  String get ivWastePiecesCol;

  /// No description provided for @ivWasteCostCol.
  ///
  /// In es, this message translates to:
  /// **'Costo'**
  String get ivWasteCostCol;

  /// No description provided for @mermaLine.
  ///
  /// In es, this message translates to:
  /// **'{count} × {name}'**
  String mermaLine(int count, String name);

  /// No description provided for @ivWasteFor.
  ///
  /// In es, this message translates to:
  /// **'Para {name}'**
  String ivWasteFor(String name);

  /// No description provided for @cashSlipTitle.
  ///
  /// In es, this message translates to:
  /// **'COMPROBANTE DE SALIDA'**
  String get cashSlipTitle;

  /// No description provided for @cashSlipFolio.
  ///
  /// In es, this message translates to:
  /// **'Folio {folio}'**
  String cashSlipFolio(String folio);

  /// No description provided for @cashSlipDate.
  ///
  /// In es, this message translates to:
  /// **'Fecha'**
  String get cashSlipDate;

  /// No description provided for @cashSlipShift.
  ///
  /// In es, this message translates to:
  /// **'Turno'**
  String get cashSlipShift;

  /// No description provided for @cashSlipShiftOpened.
  ///
  /// In es, this message translates to:
  /// **'abierto {at}'**
  String cashSlipShiftOpened(String at);

  /// No description provided for @cashSlipReason.
  ///
  /// In es, this message translates to:
  /// **'Motivo'**
  String get cashSlipReason;

  /// No description provided for @cashSlipWhat.
  ///
  /// In es, this message translates to:
  /// **'Qué: {what}'**
  String cashSlipWhat(String what);

  /// No description provided for @cashSlipReceived.
  ///
  /// In es, this message translates to:
  /// **'Recibió: {name}'**
  String cashSlipReceived(String name);

  /// No description provided for @cashSlipGiven.
  ///
  /// In es, this message translates to:
  /// **'Entregó: {name}'**
  String cashSlipGiven(String name);

  /// No description provided for @cashSlipAmount.
  ///
  /// In es, this message translates to:
  /// **'CANTIDAD'**
  String get cashSlipAmount;

  /// No description provided for @cashSlipUrgent.
  ///
  /// In es, this message translates to:
  /// **'*** URGENTE ***'**
  String get cashSlipUrgent;

  /// No description provided for @cashSlipUrgentWhy.
  ///
  /// In es, this message translates to:
  /// **'Por qué: {why}'**
  String cashSlipUrgentWhy(String why);

  /// No description provided for @cashSlipToReview.
  ///
  /// In es, this message translates to:
  /// **'Sin PIN · Por revisar del dueño'**
  String get cashSlipToReview;

  /// No description provided for @cashSlipSignReceived.
  ///
  /// In es, this message translates to:
  /// **'Firma de quien recibe'**
  String get cashSlipSignReceived;

  /// No description provided for @cashSlipSignGiven.
  ///
  /// In es, this message translates to:
  /// **'Firma de quien entrega'**
  String get cashSlipSignGiven;

  /// No description provided for @cashSlipKeep.
  ///
  /// In es, this message translates to:
  /// **'Guarde este papel en la caja.'**
  String get cashSlipKeep;

  /// No description provided for @npHintDropFree.
  ///
  /// In es, this message translates to:
  /// **'Sin PIN · no cuenta'**
  String get npHintDropFree;

  /// No description provided for @npHintDropPin.
  ///
  /// In es, this message translates to:
  /// **'Con PIN'**
  String get npHintDropPin;

  /// No description provided for @npWhoReceived.
  ///
  /// In es, this message translates to:
  /// **'¿Quién recibió el dinero? (obligatorio)'**
  String get npWhoReceived;

  /// No description provided for @npSlipNotice.
  ///
  /// In es, this message translates to:
  /// **'Se imprime un comprobante para que firme quien recibe. El dueño lo verá en Turnos como «Por revisar».'**
  String get npSlipNotice;

  /// No description provided for @npOverNotice.
  ///
  /// In es, this message translates to:
  /// **'Esta salida pasa del límite sin PIN: al guardar se pide el PIN del encargado o dueño, o se guarda como Urgente.'**
  String get npOverNotice;

  /// No description provided for @npInNotice.
  ///
  /// In es, this message translates to:
  /// **'Sin PIN. El dueño lo verá en Turnos como aviso.'**
  String get npInNotice;

  /// No description provided for @npInPinNotice.
  ///
  /// In es, this message translates to:
  /// **'El dueño pide PIN del encargado para meter dinero.'**
  String get npInPinNotice;

  /// No description provided for @npSaveAndPrint.
  ///
  /// In es, this message translates to:
  /// **'Guardar e imprimir comprobante'**
  String get npSaveAndPrint;

  /// No description provided for @npOnBehalf.
  ///
  /// In es, this message translates to:
  /// **'Sin PIN. Queda a nombre de: {name}'**
  String npOnBehalf(String name);

  /// No description provided for @npBadgeIn.
  ///
  /// In es, this message translates to:
  /// **'Sin PIN · queda como aviso'**
  String get npBadgeIn;

  /// No description provided for @npBadgeInPin.
  ///
  /// In es, this message translates to:
  /// **'Meter dinero pide PIN'**
  String get npBadgeInPin;

  /// No description provided for @npBadgeDrop.
  ///
  /// In es, this message translates to:
  /// **'Sin PIN · no cuenta en el límite'**
  String get npBadgeDrop;

  /// No description provided for @npBadgeDropPin.
  ///
  /// In es, this message translates to:
  /// **'Con PIN del encargado'**
  String get npBadgeDropPin;

  /// No description provided for @npBadgeLeft.
  ///
  /// In es, this message translates to:
  /// **'Sin PIN · te quedan {left} de {limit} en este turno'**
  String npBadgeLeft(String left, String limit);

  /// No description provided for @npOverTitle.
  ///
  /// In es, this message translates to:
  /// **'Esta salida pasa del límite sin PIN'**
  String get npOverTitle;

  /// No description provided for @npOverTitleDrop.
  ///
  /// In es, this message translates to:
  /// **'Esta salida necesita PIN'**
  String get npOverTitleDrop;

  /// No description provided for @npOverWhat.
  ///
  /// In es, this message translates to:
  /// **'{reason} de {amount}.'**
  String npOverWhat(String reason, String amount);

  /// No description provided for @npOverWhatTo.
  ///
  /// In es, this message translates to:
  /// **'{reason} de {amount} a «{payee}».'**
  String npOverWhatTo(String reason, String amount, String payee);

  /// No description provided for @npOverLeft.
  ///
  /// In es, this message translates to:
  /// **'En este turno puedes sacar hasta {left} más sin PIN.'**
  String npOverLeft(String left);

  /// No description provided for @npAskPin.
  ///
  /// In es, this message translates to:
  /// **'Pedir PIN del encargado o dueño'**
  String get npAskPin;

  /// No description provided for @npAskPinDetail.
  ///
  /// In es, this message translates to:
  /// **'Como siempre. Funciona sin internet si ya entró en esta tableta.'**
  String get npAskPinDetail;

  /// No description provided for @npUrgent.
  ///
  /// In es, this message translates to:
  /// **'No hay encargado: guardar como Urgente'**
  String get npUrgent;

  /// No description provided for @npUrgentDetail.
  ///
  /// In es, this message translates to:
  /// **'Se guarda sin PIN, sale primero en la lista del dueño y él decide si estuvo bien.'**
  String get npUrgentDetail;

  /// No description provided for @npUrgentWhy.
  ///
  /// In es, this message translates to:
  /// **'¿Por qué no podía esperar? (obligatorio)'**
  String get npUrgentWhy;

  /// No description provided for @npUrgentWhyMissing.
  ///
  /// In es, this message translates to:
  /// **'Escribe por qué no podía esperar'**
  String get npUrgentWhyMissing;

  /// No description provided for @npUrgentPrints.
  ///
  /// In es, this message translates to:
  /// **'Se imprime el comprobante con la leyenda URGENTE para que firme quien recibe.'**
  String get npUrgentPrints;

  /// No description provided for @npUrgentSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar como Urgente e imprimir'**
  String get npUrgentSave;

  /// No description provided for @npSlipPrinted.
  ///
  /// In es, this message translates to:
  /// **'Salida guardada. Comprobante {folio} impreso.'**
  String npSlipPrinted(String folio);

  /// No description provided for @npSlipNotPrinted.
  ///
  /// In es, this message translates to:
  /// **'Salida guardada ({folio}), pero no se imprimió el comprobante.'**
  String npSlipNotPrinted(String folio);

  /// No description provided for @npReprint.
  ///
  /// In es, this message translates to:
  /// **'Reimprimir'**
  String get npReprint;

  /// No description provided for @npTag.
  ///
  /// In es, this message translates to:
  /// **'Sin PIN'**
  String get npTag;

  /// No description provided for @npTagUrgent.
  ///
  /// In es, this message translates to:
  /// **'Urgente'**
  String get npTagUrgent;

  /// No description provided for @npStateUrgent.
  ///
  /// In es, this message translates to:
  /// **'Urgente'**
  String get npStateUrgent;

  /// No description provided for @npStatePending.
  ///
  /// In es, this message translates to:
  /// **'Por revisar'**
  String get npStatePending;

  /// No description provided for @npStateNotice.
  ///
  /// In es, this message translates to:
  /// **'Aviso'**
  String get npStateNotice;

  /// No description provided for @npStateReviewed.
  ///
  /// In es, this message translates to:
  /// **'Revisado'**
  String get npStateReviewed;

  /// No description provided for @npStateUnauthorized.
  ///
  /// In es, this message translates to:
  /// **'No autorizado'**
  String get npStateUnauthorized;

  /// No description provided for @npEmpty.
  ///
  /// In es, this message translates to:
  /// **'No hay movimientos sin PIN por revisar.'**
  String get npEmpty;

  /// No description provided for @npListHint.
  ///
  /// In es, this message translates to:
  /// **'Las entradas sin PIN solo se muestran como aviso. Las salidas con PIN no aparecen aquí: ya las aprobó alguien.'**
  String get npListHint;

  /// No description provided for @npPickOne.
  ///
  /// In es, this message translates to:
  /// **'Elige un movimiento para ver el detalle.'**
  String get npPickOne;

  /// No description provided for @npDetailReason.
  ///
  /// In es, this message translates to:
  /// **'Motivo'**
  String get npDetailReason;

  /// No description provided for @npDetailWhat.
  ///
  /// In es, this message translates to:
  /// **'Qué'**
  String get npDetailWhat;

  /// No description provided for @npDetailReceived.
  ///
  /// In es, this message translates to:
  /// **'Recibió'**
  String get npDetailReceived;

  /// No description provided for @npDetailGiven.
  ///
  /// In es, this message translates to:
  /// **'Entregó'**
  String get npDetailGiven;

  /// No description provided for @npDetailWhen.
  ///
  /// In es, this message translates to:
  /// **'Cuándo'**
  String get npDetailWhen;

  /// No description provided for @npDetailShift.
  ///
  /// In es, this message translates to:
  /// **'turno abierto {at}'**
  String npDetailShift(String at);

  /// No description provided for @npDetailWhyUrgent.
  ///
  /// In es, this message translates to:
  /// **'Por qué urgente'**
  String get npDetailWhyUrgent;

  /// No description provided for @npDetailRules.
  ///
  /// In es, this message translates to:
  /// **'Reglas'**
  String get npDetailRules;

  /// No description provided for @npDetailOutside.
  ///
  /// In es, this message translates to:
  /// **'Fuera de lo que permites sin PIN (pasó del límite o la opción estaba apagada)'**
  String get npDetailOutside;

  /// No description provided for @npDetailFolio.
  ///
  /// In es, this message translates to:
  /// **'Folio {folio}'**
  String npDetailFolio(String folio);

  /// No description provided for @npReviewedBy.
  ///
  /// In es, this message translates to:
  /// **'Revisado por {name} · {at}'**
  String npReviewedBy(String name, String at);

  /// No description provided for @npOwnerNote.
  ///
  /// In es, this message translates to:
  /// **'Nota del dueño (opcional)'**
  String get npOwnerNote;

  /// No description provided for @npMarkReviewed.
  ///
  /// In es, this message translates to:
  /// **'Marcar como revisado'**
  String get npMarkReviewed;

  /// No description provided for @npMarkUnauthorized.
  ///
  /// In es, this message translates to:
  /// **'No estuvo bien: marcar como no autorizado'**
  String get npMarkUnauthorized;

  /// No description provided for @npStaysInHistory.
  ///
  /// In es, this message translates to:
  /// **'Queda en el historial del cajero con tu nota. El dinero ya salió; el corte no cambia.'**
  String get npStaysInHistory;

  /// No description provided for @npAlreadyReviewed.
  ///
  /// In es, this message translates to:
  /// **'Alguien ya revisó este movimiento.'**
  String get npAlreadyReviewed;

  /// No description provided for @npTabTitle.
  ///
  /// In es, this message translates to:
  /// **'Movimientos sin PIN'**
  String get npTabTitle;

  /// No description provided for @npTabHint.
  ///
  /// In es, this message translates to:
  /// **'Lo que el cajero hizo sin PIN del encargado. Urgente primero.'**
  String get npTabHint;

  /// No description provided for @npShowReviewed.
  ///
  /// In es, this message translates to:
  /// **'Ver también los revisados'**
  String get npShowReviewed;

  /// No description provided for @npToReview.
  ///
  /// In es, this message translates to:
  /// **'Por revisar'**
  String get npToReview;

  /// No description provided for @npSettings.
  ///
  /// In es, this message translates to:
  /// **'Ajustes de caja'**
  String get npSettings;

  /// No description provided for @ltTabCash.
  ///
  /// In es, this message translates to:
  /// **'Caja'**
  String get ltTabCash;

  /// No description provided for @crTitle.
  ///
  /// In es, this message translates to:
  /// **'Lo que el cajero puede hacer sin PIN'**
  String get crTitle;

  /// No description provided for @crIntro.
  ///
  /// In es, this message translates to:
  /// **'Para cuando en la panadería solo están el cajero y el panadero. Todo lo que se haga sin PIN queda «Por revisar» en Turnos. Funciona igual sin internet: la tableta lleva la cuenta del turno.'**
  String get crIntro;

  /// No description provided for @crIntroLight.
  ///
  /// In es, this message translates to:
  /// **'Para cuando en la panadería solo están el cajero y el panadero. Todo lo que se haga sin PIN queda «Por revisar» aquí, en Administrar › Caja.'**
  String get crIntroLight;

  /// No description provided for @crCashIn.
  ///
  /// In es, this message translates to:
  /// **'Meter dinero sin PIN'**
  String get crCashIn;

  /// No description provided for @crCashInDetail.
  ///
  /// In es, this message translates to:
  /// **'Fondo de cambio, regreso de cambio u otro. Siempre con motivo.'**
  String get crCashInDetail;

  /// No description provided for @crCashOut.
  ///
  /// In es, this message translates to:
  /// **'Sacar dinero sin PIN'**
  String get crCashOut;

  /// No description provided for @crCashOutDetail.
  ///
  /// In es, this message translates to:
  /// **'Compras, pagos a personas y proveedores. Pide a quién se le dio e imprime comprobante. 0 lo apaga.'**
  String get crCashOutDetail;

  /// No description provided for @crUpTo.
  ///
  /// In es, this message translates to:
  /// **'hasta'**
  String get crUpTo;

  /// No description provided for @crPerShift.
  ///
  /// In es, this message translates to:
  /// **'por turno'**
  String get crPerShift;

  /// No description provided for @crSafeDrop.
  ///
  /// In es, this message translates to:
  /// **'Retiro a caja fuerte sin PIN'**
  String get crSafeDrop;

  /// No description provided for @crSafeDropDetail.
  ///
  /// In es, this message translates to:
  /// **'No cuenta en el límite: el dinero sigue en la panadería. Sigue el aviso al pasar de \$3,000.'**
  String get crSafeDropDetail;

  /// No description provided for @crBankDrop.
  ///
  /// In es, this message translates to:
  /// **'Depósito al banco sin PIN'**
  String get crBankDrop;

  /// No description provided for @crBankDropDetail.
  ///
  /// In es, this message translates to:
  /// **'No cuenta en el límite. Pide quién lo llevó e imprime comprobante.'**
  String get crBankDropDetail;

  /// No description provided for @crUrgent.
  ///
  /// In es, this message translates to:
  /// **'Permitir «Urgente» si no hay encargado'**
  String get crUrgent;

  /// No description provided for @crUrgentDetail.
  ///
  /// In es, this message translates to:
  /// **'Para salidas arriba del límite que no pueden esperar. Sale primero en Por revisar.'**
  String get crUrgentDetail;

  /// No description provided for @crMerma.
  ///
  /// In es, this message translates to:
  /// **'Merma sin PIN'**
  String get crMerma;

  /// No description provided for @crMermaDetail.
  ///
  /// In es, this message translates to:
  /// **'El límite del botón «Merma» de Caja y de Inventario: arriba de esto se pide PIN.'**
  String get crMermaDetail;

  /// No description provided for @crPiecesOr.
  ///
  /// In es, this message translates to:
  /// **'pzas o'**
  String get crPiecesOr;

  /// No description provided for @crAlwaysPin.
  ///
  /// In es, this message translates to:
  /// **'Siempre con PIN, como hoy: devoluciones, cancelar una venta ya cobrada y descuentos sobre el límite. El cajero nunca ve cuánto debería haber en la caja; solo ve cuánto le queda del límite sin PIN.'**
  String get crAlwaysPin;

  /// No description provided for @crInvalid.
  ///
  /// In es, this message translates to:
  /// **'Revisa las cantidades: solo números, sin negativos.'**
  String get crInvalid;

  /// No description provided for @crSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get crSave;

  /// No description provided for @crSaved.
  ///
  /// In es, this message translates to:
  /// **'Guardado. Las tabletas lo reciben al sincronizar.'**
  String get crSaved;

  /// No description provided for @crSavedLight.
  ///
  /// In es, this message translates to:
  /// **'Guardado en esta tableta.'**
  String get crSavedLight;

  /// No description provided for @npToReviewCount.
  ///
  /// In es, this message translates to:
  /// **'Por revisar · {count}'**
  String npToReviewCount(int count);

  /// No description provided for @npQuoted.
  ///
  /// In es, this message translates to:
  /// **'«{text}»'**
  String npQuoted(String text);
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
