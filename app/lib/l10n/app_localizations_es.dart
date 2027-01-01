// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Cowbread POS';

  @override
  String get commonConfirm => 'Confirmar';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get dateRangeQuick => 'Rápido';

  @override
  String get dateRangeToday => 'Hoy';

  @override
  String get dateRangeYesterday => 'Ayer';

  @override
  String get dateRangeLast7 => 'Últimos 7 días';

  @override
  String get dateRangeLast30 => 'Últimos 30 días';

  @override
  String get dateRangeThisMonth => 'Este mes';

  @override
  String get dateRangeLastMonth => 'Mes pasado';

  @override
  String get dateRangePick => 'Elige el día de inicio y el de fin';

  @override
  String get dateRangeApply => 'Aplicar';

  @override
  String dateRangeDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String get commonAccept => 'Aceptar';

  @override
  String get commonSave => 'Guardar';

  @override
  String get commonClose => 'Cerrar';

  @override
  String get commonLogout => 'Cerrar sesión';

  @override
  String get commonRetry => 'Reintentar';

  @override
  String get commonBack => 'Regresar';

  @override
  String get validationFailed => 'Revisa los datos.';

  @override
  String get statusOnline => 'En línea';

  @override
  String get statusOffline => 'Sin conexión';

  @override
  String get navSales => 'Ventas';

  @override
  String get navCash => 'Caja';

  @override
  String get navProduction => 'Producción';

  @override
  String get navOrders => 'Pedidos';

  @override
  String get navOven => 'Horno';

  @override
  String get navCatalog => 'Catálogo';

  @override
  String get navStaff => 'Personal';

  @override
  String get navDevices => 'Dispositivos';

  @override
  String get navBranches => 'Sucursales';

  @override
  String get navReports => 'Reportes';

  @override
  String get navAudit => 'Auditoría';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get enrollmentTitle => 'Inscripción de Dispositivo';

  @override
  String get enrollmentSubtitle =>
      'Ingresa el código generado en el portal de administración';

  @override
  String get enrollmentCodeLabel => 'Código de inscripción';

  @override
  String get enrollmentCodeHint => 'Ej. 8 caracteres';

  @override
  String get enrollmentServerUrlLabel => 'URL del servidor';

  @override
  String get enrollmentServerUrlHint => 'http://localhost:3000';

  @override
  String get enrollmentSubmitButton => 'Inscribir dispositivo';

  @override
  String get enrollmentSubmitting => 'Inscribiendo...';

  @override
  String get enrollmentSuccess => 'Dispositivo inscrito correctamente';

  @override
  String get enrollmentCodeInvalid => 'El código es inválido o ha expirado';

  @override
  String get enrollmentRateLimited =>
      'Demasiados intentos. Espera unos minutos e intenta de nuevo.';

  @override
  String get enrollmentValidationFailed => 'Revisa el código ingresado.';

  @override
  String get enrollmentNetworkError =>
      'Error de conexión con el servidor. Verifique la URL y la red.';

  @override
  String get enrollmentInvalidUrl =>
      'Ingrese una URL válida (ej. http://192.168.1.100:3000)';

  @override
  String get enrollmentCodeRequired =>
      'El código debe tener exactamente 8 caracteres';

  @override
  String get loginSelectStaff => 'Selecciona tu usuario';

  @override
  String get loginEnterPin => 'Ingresa tu PIN';

  @override
  String get loginPinHint => 'PIN de 4 a 6 dígitos';

  @override
  String get loginButton => 'Entrar';

  @override
  String get loginInvalidPin => 'PIN incorrecto';

  @override
  String get loginLocked =>
      'Demasiados intentos fallidos. Bloqueado temporalmente.';

  @override
  String loginLockedUntil(String time) {
    return 'Demasiados intentos. Bloqueado hasta las $time.';
  }

  @override
  String get loginStaffNotAllowed =>
      'Usuario no autorizado en esta sucursal o inactivo';

  @override
  String get loginOfflineSession => 'Sesión sin conexión';

  @override
  String get loginNoStaff =>
      'No hay personal disponible. Sincroniza el dispositivo.';

  @override
  String get loginSyncSuccess => 'Personal sincronizado correctamente';

  @override
  String get loginSyncFailed => 'Error al sincronizar personal con el servidor';

  @override
  String get backofficeLoginTitle => 'Acceso a Administración';

  @override
  String get backofficeEmailLabel => 'Correo electrónico';

  @override
  String get backofficePasswordLabel => 'Contraseña';

  @override
  String get backofficeLoginButton => 'Iniciar sesión';

  @override
  String get backofficeInvalidCredentials => 'Credenciales inválidas';

  @override
  String backofficeLockedUntil(String time) {
    return 'Demasiados intentos. Bloqueado hasta las $time.';
  }

  @override
  String get backofficeTitle => 'Panel de Administración';

  @override
  String get backofficeNoPermissions =>
      'No tiene permisos para acceder a ninguna sección';

  @override
  String get branchesTitle => 'Sucursales';

  @override
  String get branchesNew => 'Nueva sucursal';

  @override
  String get branchesEdit => 'Editar sucursal';

  @override
  String get branchesCode => 'Código';

  @override
  String get branchesName => 'Nombre';

  @override
  String get branchesAddress => 'Dirección';

  @override
  String get branchesTimezone => 'Zona horaria';

  @override
  String get branchesStatus => 'Estado';

  @override
  String get branchesActive => 'Activa';

  @override
  String get branchesInactive => 'Inactiva';

  @override
  String get branchesCodeImmutable => 'El código no se puede modificar';

  @override
  String get branchesCodeInvalid =>
      'El código debe tener entre 2 y 10 caracteres alfanuméricos en mayúsculas';

  @override
  String get branchesNameRequired => 'El nombre es obligatorio';

  @override
  String get branchesNameInvalid =>
      'El nombre debe tener entre 1 y 120 caracteres';

  @override
  String get branchesTimezoneRequired => 'La zona horaria es obligatoria';

  @override
  String get branchesEmpty => 'No hay sucursales registradas';

  @override
  String get branchesCreateSuccess => 'Sucursal creada exitosamente';

  @override
  String get branchesUpdateSuccess => 'Sucursal actualizada exitosamente';

  @override
  String get branchesCodeConflict => 'Ya existe una sucursal con ese código';

  @override
  String get branchesErrorLoading => 'Error al cargar las sucursales';

  @override
  String get branchesSaving => 'Guardando...';

  @override
  String get timezoneMexicoCity => 'Centro (Ciudad de México)';

  @override
  String get timezoneCancun => 'Sureste (Cancún)';

  @override
  String get timezoneMerida => 'Centro (Mérida)';

  @override
  String get timezoneMonterrey => 'Centro (Monterrey)';

  @override
  String get timezoneMatamoros => 'Frontera Norte (Matamoros)';

  @override
  String get timezoneChihuahua => 'Montaña (Chihuahua)';

  @override
  String get timezoneCiudadJuarez => 'Frontera Norte (Ciudad Juárez)';

  @override
  String get timezoneOjinaga => 'Frontera Norte (Ojinaga)';

  @override
  String get timezoneMazatlan => 'Pacífico (Mazatlán)';

  @override
  String get timezoneBahiaBanderas => 'Centro (Bahía de Banderas)';

  @override
  String get timezoneHermosillo => 'Pacífico (Hermosillo)';

  @override
  String get timezoneTijuana => 'Noroeste (Tijuana)';

  @override
  String get approvalTitle => 'Aprobación de Gerente';

  @override
  String get approvalPinPrompt =>
      'Ingrese PIN de gerente para aprobar esta acción';

  @override
  String get approvalGranted => 'Acción aprobada';

  @override
  String get approvalDenied => 'Aprobación denegada';

  @override
  String get approvalSelectApprover => 'Selecciona quién autoriza';

  @override
  String get approvalNoApprovers =>
      'No hay personal con permiso para autorizar esta acción';

  @override
  String get approvalPermissionDenied =>
      'El usuario no tiene permiso para autorizar esta acción';

  @override
  String get approvalInvalidPin => 'PIN incorrecto';

  @override
  String get approvalLocked => 'Demasiados intentos. Bloqueado temporalmente.';

  @override
  String get debugOpenDrawerNoSale => 'Abrir cajón sin venta (demo)';

  @override
  String get deviceRevokedTitle => 'Dispositivo revocado';

  @override
  String get deviceRevokedMessage =>
      'Este dispositivo ha sido revocado. Los datos locales serán eliminados.';

  @override
  String get placeholderSectionTitle => 'Sección en desarrollo';

  @override
  String get placeholderSectionMessage =>
      'Esta funcionalidad estará disponible en un próximo hito.';

  @override
  String get commonRefresh => 'Actualizar';

  @override
  String get adminConflict => 'Ya existe un registro con esos datos.';

  @override
  String get adminNotFound => 'Ya no existe. Actualiza la lista.';

  @override
  String get adminPermissionDenied => 'No tienes permiso para hacer esto.';

  @override
  String get allBranches => 'Todas las sucursales';

  @override
  String get allRoles => 'Todos los puestos';

  @override
  String get roleOwner => 'Dueño';

  @override
  String get roleBranchManager => 'Gerente de sucursal';

  @override
  String get roleCashier => 'Cajero';

  @override
  String get roleBaker => 'Panadero';

  @override
  String get staffTitle => 'Personal';

  @override
  String get staffNew => 'Nueva persona';

  @override
  String get staffEdit => 'Editar persona';

  @override
  String get staffFullName => 'Nombre completo';

  @override
  String get staffFullNameInvalid =>
      'Escribe el nombre completo (máximo 120 caracteres)';

  @override
  String get staffDisplayName => 'Nombre en la caja';

  @override
  String get staffDisplayNameHelp => 'Así aparece en la pantalla de PIN';

  @override
  String get staffDisplayNameInvalid =>
      'Escribe un nombre corto (máximo 30 caracteres)';

  @override
  String get staffRole => 'Puesto';

  @override
  String get staffBranch => 'Sucursal';

  @override
  String get staffBranches => 'Sucursales';

  @override
  String get staffBranchesRequired => 'Elige al menos una sucursal';

  @override
  String get staffEmail => 'Correo';

  @override
  String get staffEmailOptional =>
      'Correo (opcional, para entrar a la administración)';

  @override
  String get staffEmailRequired =>
      'El correo es obligatorio para entrar a la administración';

  @override
  String get staffEmailInvalid => 'Escribe un correo válido';

  @override
  String get staffPassword => 'Contraseña';

  @override
  String get staffNewPasswordOptional =>
      'Nueva contraseña (déjala vacía para no cambiarla)';

  @override
  String get staffPasswordHelp =>
      'Mínimo 10 caracteres. Cambiarla cierra sus sesiones abiertas.';

  @override
  String get staffPasswordRequired => 'El dueño necesita contraseña';

  @override
  String get staffPasswordTooShort =>
      'La contraseña debe tener al menos 10 caracteres';

  @override
  String get staffPin => 'PIN (4 a 6 dígitos)';

  @override
  String get staffPinConfirm => 'Repite el PIN';

  @override
  String get staffPinInvalid => 'El PIN debe tener de 4 a 6 dígitos';

  @override
  String get staffPinMismatch => 'Los PIN no coinciden';

  @override
  String get staffShowInactive => 'Mostrar dados de baja';

  @override
  String get staffActive => 'Activo';

  @override
  String get staffInactive => 'Dado de baja';

  @override
  String get staffLocked => 'Bloqueado';

  @override
  String get staffEmpty => 'No hay personal con estos filtros';

  @override
  String get staffErrorLoading => 'Error al cargar el personal';

  @override
  String get staffCreated => 'Persona agregada';

  @override
  String get staffUpdated => 'Cambios guardados';

  @override
  String get staffResetPin => 'Cambiar PIN';

  @override
  String get staffResetPinMessage =>
      'El nuevo PIN funciona de inmediato. Se desbloquea la cuenta y se cierran sus sesiones abiertas.';

  @override
  String get staffPinChanged => 'PIN cambiado';

  @override
  String get staffDeactivate => 'Dar de baja';

  @override
  String get staffReactivate => 'Reactivar';

  @override
  String get staffDeactivateMessage =>
      'Ya no podrá entrar a ninguna caja ni a la administración y se cierran sus sesiones abiertas. Su historial se conserva y puedes reactivarla después.';

  @override
  String get staffDeactivated => 'Persona dada de baja';

  @override
  String get staffReactivated => 'Persona reactivada';

  @override
  String get staffEmailConflict => 'Ese correo ya lo usa otra persona';

  @override
  String get staffLastOwner =>
      'No se puede: debe quedar al menos un dueño activo';

  @override
  String get devicesTitle => 'Dispositivos';

  @override
  String get deviceNew => 'Nuevo dispositivo';

  @override
  String get deviceName => 'Nombre';

  @override
  String get deviceNameHelp => 'Por ejemplo: Caja 1, Mostrador';

  @override
  String get deviceNameInvalid => 'Escribe un nombre (máximo 60 caracteres)';

  @override
  String get deviceType => 'Tipo';

  @override
  String get deviceTypeTill => 'Caja';

  @override
  String get deviceTypeProduction => 'Producción';

  @override
  String get deviceLastSeen => 'Última conexión';

  @override
  String get deviceShowRevoked => 'Mostrar revocados';

  @override
  String get deviceStatusActive => 'Activo';

  @override
  String get deviceStatusPending => 'Esperando código';

  @override
  String get deviceStatusRevoked => 'Revocado';

  @override
  String get deviceBranchRequired => 'Elige la sucursal';

  @override
  String get deviceBranchInactive =>
      'No se pudo registrar: revisa que la sucursal esté activa.';

  @override
  String get deviceCreateAndGetCode => 'Registrar y ver código';

  @override
  String get deviceNewCode => 'Nuevo código';

  @override
  String get deviceNewCodeMessage => 'El código anterior deja de funcionar.';

  @override
  String get deviceRevoke => 'Revocar';

  @override
  String get deviceRevokeMessage =>
      'El dispositivo se desconecta de inmediato y ya no podrá usarse. Para volver a usarlo hay que registrarlo como nuevo.';

  @override
  String get deviceRevoked => 'Dispositivo revocado';

  @override
  String get deviceCopyCode => 'Copiar';

  @override
  String get deviceCodeDone => 'Ya lo anoté';

  @override
  String get devicesEmpty => 'No hay dispositivos con estos filtros';

  @override
  String get devicesErrorLoading => 'Error al cargar los dispositivos';

  @override
  String get auditTitle => 'Auditoría';

  @override
  String get auditAction => 'Acción';

  @override
  String get auditAllActions => 'Todas las acciones';

  @override
  String get auditPerson => 'Persona';

  @override
  String get auditAllPeople => 'Todas las personas';

  @override
  String get auditAnyDate => 'Cualquier fecha';

  @override
  String get auditClearDates => 'Quitar fechas';

  @override
  String get auditEmpty => 'No hay movimientos con estos filtros';

  @override
  String get auditLoadMore => 'Cargar más';

  @override
  String get auditSystem => 'Sistema';

  @override
  String get auditUnknownPerson => 'Persona desconocida';

  @override
  String get auditLoginSuccess => 'Inicio de sesión';

  @override
  String get auditLoginFailure => 'Intento fallido de inicio de sesión';

  @override
  String get auditLocked => 'Cuenta bloqueada por intentos';

  @override
  String get auditLogout => 'Cierre de sesión';

  @override
  String get auditApprovalGranted => 'Autorización de gerente concedida';

  @override
  String get auditApprovalDenied => 'Autorización de gerente rechazada';

  @override
  String get auditStaffCreated => 'Persona agregada';

  @override
  String get auditStaffUpdated => 'Persona modificada';

  @override
  String get auditStaffDeactivated => 'Persona dada de baja';

  @override
  String get auditStaffPinChanged => 'PIN cambiado';

  @override
  String get auditDeviceCreated => 'Dispositivo registrado';

  @override
  String get auditDeviceActivated => 'Dispositivo activado';

  @override
  String get auditDeviceRevoked => 'Dispositivo revocado';

  @override
  String get auditBranchCreated => 'Sucursal creada';

  @override
  String get auditBranchUpdated => 'Sucursal modificada';

  @override
  String staffDeactivateTitle(String name) {
    return '¿Dar de baja a $name?';
  }

  @override
  String staffResetPinTitle(String name) {
    return 'Cambiar el PIN de $name';
  }

  @override
  String deviceNewCodeTitle(String name) {
    return '¿Nuevo código para $name?';
  }

  @override
  String deviceRevokeTitle(String name) {
    return '¿Revocar $name?';
  }

  @override
  String deviceCodeTitle(String name) {
    return 'Código para $name';
  }

  @override
  String deviceCodeInstructions(String time) {
    return 'Escribe este código en la tableta al abrir la app. Vence a las $time y solo se muestra esta vez.';
  }

  @override
  String auditApprovedBy(String name) {
    return 'autorizó $name';
  }

  @override
  String get settingsAppearance => 'Apariencia';

  @override
  String get settingsAppearanceBreadcrumb => 'Ajustes · Apariencia';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get settingsThemeEspresso => 'Espresso';

  @override
  String get settingsThemeEspressoDesc => 'Oscuro cálido';

  @override
  String get settingsThemeCrema => 'Crema';

  @override
  String get settingsThemeCremaDesc => 'Claro suave';

  @override
  String get settingsThemeHighContrast => 'Alto contraste';

  @override
  String get settingsThemeHighContrastDesc => 'Máxima legibilidad';

  @override
  String get settingsThemeSystem => 'Automático';

  @override
  String get settingsThemeSystemDesc => 'Sigue al sistema';

  @override
  String get settingsAccentColor => 'Color de acento';

  @override
  String get settingsAccentAmber => 'Ámbar';

  @override
  String get settingsAccentWheat => 'Trigo';

  @override
  String get settingsAccentTerracotta => 'Terracota';

  @override
  String get settingsAccentMint => 'Menta';

  @override
  String get settingsAccentBerry => 'Mora';

  @override
  String get settingsTextSize => 'Tamaño de texto';

  @override
  String get settingsTextSizeNormal => 'Normal';

  @override
  String get settingsTextSizeLarge => 'Grande';

  @override
  String get settingsTextSizeExtraLarge => 'Muy grande';

  @override
  String get settingsButtonStyle => 'Estilo de botón de producto';

  @override
  String get settingsButtonStylePhotoAndName => 'Foto y nombre';

  @override
  String get settingsButtonStyleNameOnly => 'Solo nombre';

  @override
  String get settingsPreview => 'Vista previa';

  @override
  String get settingsPreviewProductName => 'Concha de vainilla';

  @override
  String get settingsPreviewProductPrice => '\$15.00';

  @override
  String get settingsPreviewSampleButton => 'Botón de muestra';

  @override
  String get settingsSaved => 'Ajustes guardados';

  @override
  String get catalogTitle => 'Catálogo';

  @override
  String get catalogTabProducts => 'Productos';

  @override
  String get catalogTabCategories => 'Categorías';

  @override
  String get catalogTabTaxes => 'Impuestos';

  @override
  String get catalogSearchHint => 'Buscar por nombre, SKU o código de barras';

  @override
  String get catalogAllCategories => 'Todas las categorías';

  @override
  String get catalogShowInactive => 'Mostrar inactivos';

  @override
  String get catalogNewProduct => 'Nuevo producto';

  @override
  String get catalogEditProduct => 'Editar producto';

  @override
  String get catalogNoProducts => 'No hay productos con estos filtros';

  @override
  String get catalogErrorLoading => 'No se pudo cargar el catálogo';

  @override
  String get catalogInactive => 'Inactivo';

  @override
  String catalogVariantCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count variantes',
      one: '1 variante',
    );
    return '$_temp0';
  }

  @override
  String get catalogNewCategory => 'Nueva categoría';

  @override
  String get catalogEditCategory => 'Editar categoría';

  @override
  String get catalogNoCategories => 'Aún no hay categorías';

  @override
  String get catalogCategoryName => 'Nombre de la categoría';

  @override
  String get catalogCategoryColor => 'Color';

  @override
  String get catalogCategoryNoColor => 'Sin color';

  @override
  String get catalogMoveUp => 'Subir';

  @override
  String get catalogMoveDown => 'Bajar';

  @override
  String get catalogActive => 'Activo';

  @override
  String get catalogNewTaxRate => 'Nuevo impuesto';

  @override
  String get catalogEditTaxRate => 'Editar impuesto';

  @override
  String get catalogTaxKind => 'Tipo';

  @override
  String get catalogTaxName => 'Nombre';

  @override
  String get catalogTaxRatePercent => 'Tasa (%)';

  @override
  String get catalogTaxRateInvalid => 'Escribe una tasa entre 0 y 100';

  @override
  String get catalogTaxInUse =>
      'Este impuesto lo usan productos; cámbialos antes de desactivarlo';

  @override
  String get catalogTaxPlaceholderNote =>
      'Las tasas son provisionales hasta que el contador las confirme.';

  @override
  String get catalogProductName => 'Nombre del producto';

  @override
  String get catalogProductCategory => 'Categoría';

  @override
  String get catalogProductUnit => 'Unidad';

  @override
  String get catalogUnitPiece => 'Pieza';

  @override
  String get catalogUnitKg => 'Kilo';

  @override
  String get catalogUnitPackage => 'Paquete';

  @override
  String get catalogProductDescription => 'Descripción (opcional)';

  @override
  String get catalogIva => 'IVA';

  @override
  String get catalogIeps => 'IEPS';

  @override
  String get catalogNoIeps => 'Sin IEPS';

  @override
  String get catalogPhoto => 'Foto';

  @override
  String get catalogPhotoChoose => 'Elegir foto';

  @override
  String get catalogPhotoRemove => 'Quitar foto';

  @override
  String get catalogPhotoNone => 'Sin foto';

  @override
  String get catalogDayOld => 'Pan del día anterior';

  @override
  String get catalogDayOldDiscountDays => 'Descuento después de (días)';

  @override
  String get catalogDayOldDiscountPercent => 'Descuento (%)';

  @override
  String get catalogDayOldWasteDays => 'Merma después de (días)';

  @override
  String get catalogDayOldPair =>
      'Escribe los días y el porcentaje de descuento juntos, o deja ambos vacíos';

  @override
  String get catalogDayOldWasteAfter =>
      'Los días de merma deben ser más que los días de descuento';

  @override
  String get catalogDayOldInvalid => 'Escribe un número entero';

  @override
  String get catalogVariants => 'Variantes';

  @override
  String get catalogAddVariant => 'Agregar variante';

  @override
  String get catalogRemoveVariant => 'Quitar variante';

  @override
  String get catalogVariantName => 'Variante';

  @override
  String get catalogVariantPrice => 'Precio';

  @override
  String get catalogVariantSku => 'SKU';

  @override
  String get catalogVariantBarcode => 'Código de barras';

  @override
  String catalogBranchPrice(String branch) {
    return 'Precio en $branch';
  }

  @override
  String get catalogBranchPriceHint => 'Igual que el precio base';

  @override
  String get catalogNeedsVariant =>
      'El producto necesita al menos una variante';

  @override
  String get catalogRequired => 'Obligatorio';

  @override
  String get catalogPriceInvalid => 'Escribe un precio como 12.50';

  @override
  String catalogTaxSplit(String base, String ieps, String iva) {
    return 'Base $base · IEPS $ieps · IVA $iva';
  }

  @override
  String get catalogSkuInUse => 'Ese SKU ya lo usa otra variante';

  @override
  String get catalogBarcodeInUse =>
      'Ese código de barras ya lo usa otra variante';

  @override
  String get catalogNameInUse =>
      'Ya existe una categoría activa con ese nombre';

  @override
  String get catalogNeedsActiveVariant =>
      'Un producto activo necesita al menos una variante activa';

  @override
  String get catalogSaved => 'Producto guardado';

  @override
  String get catalogCategorySaved => 'Categoría guardada';

  @override
  String get catalogTaxSaved => 'Impuesto guardado';

  @override
  String get catalogPhotoUploadFailed =>
      'No se pudo subir la foto. Usa una imagen JPG, PNG o WebP de hasta 5 MB.';

  @override
  String catalogProductSubtitle(String category, String variants) {
    return '$category · $variants';
  }

  @override
  String catalogTaxSubtitle(String kind, String rate) {
    return '$kind · $rate%';
  }

  @override
  String get navSync => 'Sincronización';

  @override
  String get syncAdminDevicesTitle => 'Dispositivos y última sincronización';

  @override
  String syncAdminDeviceLastSync(String when) {
    return 'Última sincronización: $when';
  }

  @override
  String get syncAdminDeviceNever => 'Todavía no se ha sincronizado';

  @override
  String get syncAdminQuarantineTitle => 'Registros en cuarentena';

  @override
  String get syncAdminQuarantineHelp =>
      'Registros que una caja envió y el servidor no pudo aplicar. Marcarlos como resueltos no los vuelve a aplicar.';

  @override
  String get syncAdminFilterOpen => 'Abiertos';

  @override
  String get syncAdminFilterResolved => 'Resueltos';

  @override
  String get syncAdminFilterAll => 'Todos';

  @override
  String get syncAdminEmpty => 'No hay registros en cuarentena';

  @override
  String syncAdminEntrySubtitle(
    String device,
    String occurred,
    String received,
  ) {
    return '$device · ocurrió $occurred · recibido $received';
  }

  @override
  String get syncAdminUnknownDevice => 'Dispositivo desconocido';

  @override
  String syncAdminErrorLine(String code, String message) {
    return '$code: $message';
  }

  @override
  String syncAdminResolvedLine(String when, String note) {
    return 'Resuelto el $when: $note';
  }

  @override
  String get syncAdminResolve => 'Marcar resuelto';

  @override
  String get syncAdminResolveTitle => 'Marcar registro como resuelto';

  @override
  String get syncAdminResolveHelp =>
      'El registro no se vuelve a aplicar. Anota qué se hizo con él.';

  @override
  String get syncAdminNote => 'Nota';

  @override
  String get syncAdminNoteRequired => 'Escribe una nota';

  @override
  String get syncAdminResolved => 'Registro marcado como resuelto';

  @override
  String get syncAdminAlreadyResolved => 'Este registro ya estaba resuelto';

  @override
  String get syncAdminLoadMore => 'Cargar más';

  @override
  String get gridAll => 'Todo';

  @override
  String get gridSearchHint => 'Buscar por nombre, SKU o código';

  @override
  String get gridEmpty => 'Aún no hay productos en esta caja';

  @override
  String get gridRefresh => 'Sincronizar';

  @override
  String get gridNoMatches => 'Ningún producto coincide';

  @override
  String gridPriceFrom(String price) {
    return 'Desde $price';
  }

  @override
  String get syncOnline => 'En línea';

  @override
  String get syncOffline => 'Sin conexión';

  @override
  String syncWaiting(int count) {
    return '$count en espera';
  }

  @override
  String get syncTitle => 'Sincronización';

  @override
  String syncWaitingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count registros en espera',
      one: '1 registro en espera',
      zero: 'Nada en espera',
    );
    return '$_temp0';
  }

  @override
  String syncQuarantinedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count registros en cuarentena',
      one: '1 registro en cuarentena',
      zero: 'Ningún registro en cuarentena',
    );
    return '$_temp0';
  }

  @override
  String get syncQuarantinedHelp =>
      'El servidor no pudo aplicar estos registros. El dueño los revisa en el panel, en Sincronización.';

  @override
  String get syncNow => 'Sincronizar ahora';

  @override
  String get syncDone => 'Sincronizado';

  @override
  String get syncFailed =>
      'No se pudo conectar con el servidor; se reintentará solo';

  @override
  String get saleTicketTitle => 'Ticket';

  @override
  String get saleTicketEmpty => 'Toca un producto para agregarlo';

  @override
  String get saleClear => 'Vaciar ticket';

  @override
  String get saleClearTitle => '¿Vaciar el ticket?';

  @override
  String saleClearBody(int count) {
    return 'Se quitarán $count productos sin cobrar. Queda registrado.';
  }

  @override
  String get saleClearConfirm => 'Vaciar';

  @override
  String saleLineQuantityPrice(int quantity, String price) {
    return '$quantity × $price';
  }

  @override
  String get saleSubtotal => 'Subtotal';

  @override
  String get saleDiscounts => 'Descuentos';

  @override
  String get saleTotal => 'Total';

  @override
  String get saleDiscountButton => 'Descuento';

  @override
  String get salePay => 'Cobrar';

  @override
  String saleLineTitle(String product, String variant) {
    return '$product · $variant';
  }

  @override
  String get saleLineRemove => 'Quitar';

  @override
  String get saleLineDiscount => 'Descuento a esta línea';

  @override
  String get saleLineDone => 'Listo';

  @override
  String get saleNoFolio =>
      'Esta caja aún no tiene folio. Sincronízala con el servidor una vez para poder cobrar.';

  @override
  String saleDiscountLineTitle(String name) {
    return 'Descuento: $name';
  }

  @override
  String get saleDiscountTicketTitle => 'Descuento al ticket';

  @override
  String get saleDiscountPercent => '%';

  @override
  String get saleDiscountAmount => '\$';

  @override
  String get saleDiscountValuePercent => 'Porcentaje';

  @override
  String get saleDiscountValueAmount => 'Monto en pesos';

  @override
  String saleDiscountPreview(String amount) {
    return 'Descuenta $amount';
  }

  @override
  String get saleDiscountReason => 'Motivo';

  @override
  String get saleReasonFrequent => 'Cliente frecuente';

  @override
  String get saleReasonDamaged => 'Producto dañado';

  @override
  String get saleReasonPromotion => 'Promoción';

  @override
  String get saleReasonOther => 'Otro';

  @override
  String get saleDiscountNote => 'Nota';

  @override
  String get saleDiscountNoteRequired => 'Escribe una nota para el motivo Otro';

  @override
  String get saleDiscountInvalid =>
      'Escribe un descuento válido que no pase del importe';

  @override
  String saleDiscountOverLimit(String limit) {
    return 'Más de $limit necesita la autorización de un gerente';
  }

  @override
  String get saleDiscountApprovalNeeded =>
      'Sin la autorización de un gerente no se puede aplicar este descuento';

  @override
  String get saleDiscountApply => 'Aplicar';

  @override
  String get saleDiscountRemove => 'Quitar descuento';

  @override
  String get saleDiscountTicketLabel => 'Descuento al ticket';

  @override
  String get salePaymentTitle => 'Cobrar en efectivo';

  @override
  String get salePaymentTotal => 'Total a cobrar';

  @override
  String get salePaymentReceived => 'Recibido';

  @override
  String get salePaymentExact => 'Exacto';

  @override
  String get salePaymentChange => 'Cambio';

  @override
  String salePaymentMissing(String amount) {
    return 'Faltan $amount';
  }

  @override
  String get salePaymentFinish => 'Finalizar';

  @override
  String get salePaymentFailed =>
      'No se pudo guardar la venta. Inténtalo de nuevo.';

  @override
  String get receiptTitle => 'Venta registrada';

  @override
  String receiptFolio(String folio) {
    return 'Folio $folio';
  }

  @override
  String receiptCashier(String name) {
    return 'Atendió: $name';
  }

  @override
  String get receiptTaxIncluded => 'IVA incluido';

  @override
  String receiptTaxLine(String kind, String rate, String base, String tax) {
    return '$kind $rate: base $base, impuesto $tax';
  }

  @override
  String get receiptReceived => 'Recibido';

  @override
  String get receiptChange => 'Cambio';

  @override
  String get receiptNewSale => 'Nueva venta';

  @override
  String get saleDiscountReasonRequired => 'Elige un motivo';

  @override
  String receiptLineDiscountPercent(String percent) {
    return 'Descuento $percent';
  }

  @override
  String saleChooseVariantTitle(String product) {
    return '$product: elige la presentación';
  }

  @override
  String get saleHold => 'Guardar';

  @override
  String get saleHoldTitle => 'Guardar ticket';

  @override
  String get saleHoldName => 'Nombre (opcional)';

  @override
  String get saleHoldNameHint => 'Por ejemplo: Señora del rebozo';

  @override
  String saleHeldOpen(int count) {
    return 'En espera ($count)';
  }

  @override
  String get saleHeldTitle => 'Tickets en espera';

  @override
  String get saleHeldEmpty => 'No hay tickets en espera';

  @override
  String get saleHeldUnnamed => 'Ticket sin nombre';

  @override
  String saleHeldSubtitle(String time, int count, String total) {
    return '$time · $count productos · $total';
  }

  @override
  String get saleHeldResume => 'Retomar';

  @override
  String get saleHeldDiscard => 'Descartar';

  @override
  String get saleHeldBusy =>
      'Cobra o guarda el ticket actual antes de retomar otro';

  @override
  String get saleMenu => 'Más opciones';

  @override
  String get saleMenuRefund => 'Devolución';

  @override
  String get saleMenuVoid => 'Cancelar venta';

  @override
  String get refundFolio => 'Folio del ticket';

  @override
  String get refundFolioHint => 'Por ejemplo: SUC1-02-000153';

  @override
  String get refundSearch => 'Buscar';

  @override
  String get refundNotFound =>
      'No se encontró esa venta. Sin conexión solo se encuentran las ventas de esta caja.';

  @override
  String refundSaleTitle(String folio) {
    return 'Venta $folio';
  }

  @override
  String refundLineUnits(int left, int quantity) {
    return '$left de $quantity por devolver';
  }

  @override
  String get refundRestock => 'Vuelve al inventario';

  @override
  String get refundReason => 'Motivo';

  @override
  String get refundReasonCustomerReturn => 'El cliente lo devolvió';

  @override
  String get refundReasonWrongItem => 'Producto equivocado';

  @override
  String get refundReasonQuality => 'Calidad';

  @override
  String get refundReasonCashierError => 'Error de cobro';

  @override
  String get refundReasonOther => 'Otro';

  @override
  String get refundNote => 'Nota';

  @override
  String get refundNoteRequired => 'Escribe una nota para el motivo Otro';

  @override
  String get refundReasonRequired => 'Elige un motivo';

  @override
  String get refundNothing => 'Elige al menos una pieza';

  @override
  String refundGiveBack(String amount) {
    return 'Entregar $amount al cliente';
  }

  @override
  String get refundConfirm => 'Devolver';

  @override
  String get voidConfirm => 'Cancelar venta';

  @override
  String get refundApprovalNeeded =>
      'Sin la autorización de un gerente no se puede hacer';

  @override
  String refundTooMany(int lineNo, int left) {
    return 'En la línea $lineNo solo quedan $left piezas';
  }

  @override
  String get voidOtherTill =>
      'Solo se puede cancelar en la caja que hizo la venta';

  @override
  String get voidOtherDay => 'Solo se puede cancelar el mismo día de la venta';

  @override
  String get voidAlreadyReturned =>
      'Esta venta ya no tiene piezas por devolver';

  @override
  String get refundAlreadyReturned => 'Esta venta ya se devolvió completa';

  @override
  String get refundDoneTitle => 'Devolución registrada';

  @override
  String get voidDoneTitle => 'Venta cancelada';

  @override
  String get salesTitle => 'Ventas';

  @override
  String get salesFolioSearch => 'Buscar folio';

  @override
  String get salesEmpty => 'No hay ventas con estos filtros';

  @override
  String get salesLoadMore => 'Cargar más';

  @override
  String salesShownSummary(int count, String total, String refunded) {
    return '$count ventas mostradas · cobrado $total · devuelto $refunded';
  }

  @override
  String get salesForbidden => 'No tienes acceso a las ventas de esa sucursal';

  @override
  String get salesColFolio => 'Folio';

  @override
  String get salesColDate => 'Fecha';

  @override
  String get salesColCashier => 'Atendió';

  @override
  String get salesColStatus => 'Estado';

  @override
  String get salesColItems => 'Renglones';

  @override
  String get salesColTotal => 'Total';

  @override
  String get salesColRefunded => 'Devuelto';

  @override
  String get salesStatusCompleted => 'Completada';

  @override
  String get salesStatusPartiallyRefunded => 'Devolución parcial';

  @override
  String get salesStatusRefunded => 'Devuelta';

  @override
  String get salesStatusVoided => 'Cancelada';

  @override
  String salesDetailTitle(String folio) {
    return 'Venta $folio';
  }

  @override
  String salesDetailMeta(
    String date,
    String branch,
    String device,
    String cashier,
  ) {
    return '$date · $branch · $device · atendió $cashier';
  }

  @override
  String get salesDetailLines => 'Productos';

  @override
  String salesLineName(String product, String variant) {
    return '$product · $variant';
  }

  @override
  String salesLineQty(int quantity, String price) {
    return '$quantity × $price';
  }

  @override
  String salesLineDiscount(String amount) {
    return 'Descuento $amount';
  }

  @override
  String salesLineRefunded(int quantity) {
    return 'Devueltas: $quantity';
  }

  @override
  String get salesDetailDiscounts => 'Descuentos';

  @override
  String get salesDiscountOrder => 'A toda la venta';

  @override
  String salesDiscountLine(int lineNo) {
    return 'Al renglón $lineNo';
  }

  @override
  String salesDiscountRow(
    String scope,
    String value,
    String amount,
    String reason,
  ) {
    return '$scope: $value = $amount · $reason';
  }

  @override
  String salesDiscountApproved(String name) {
    return 'Autorizó: $name';
  }

  @override
  String get salesDetailTaxes => 'Impuestos por tasa';

  @override
  String get salesDetailPayment => 'Pago';

  @override
  String salesPaymentCash(String amount, String tendered, String change) {
    return 'Efectivo $amount · recibido $tendered · cambio $change';
  }

  @override
  String get salesDetailVoided => 'Quitados del ticket antes de cobrar';

  @override
  String salesVoidedRow(int quantity, String price, String time, String staff) {
    return '$quantity × $price · $time · $staff';
  }

  @override
  String get salesDetailRefunds => 'Devoluciones y cancelaciones';

  @override
  String get salesRefundKindRefund => 'Devolución';

  @override
  String get salesRefundKindVoid => 'Cancelación';

  @override
  String salesRefundRow(
    String kind,
    String date,
    String amount,
    String reason,
  ) {
    return '$kind · $date · $amount · $reason';
  }

  @override
  String salesRefundLineRow(int lineNo, int quantity, String amount) {
    return 'Renglón $lineNo: $quantity pza · $amount';
  }

  @override
  String get salesNone => 'Ninguno';

  @override
  String get salesGross => 'Subtotal';

  @override
  String get salesDiscountTotal => 'Descuentos';

  @override
  String get salesTotal => 'Total';

  @override
  String get salesRefundedTotal => 'Devuelto';

  @override
  String get deviceFolioPrefix => 'Prefijo de folio';

  @override
  String salesDateRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get cashLoadFailed => 'No se pudo leer el estado de la caja';

  @override
  String get cashOpenHint => 'Cuenta el fondo de caja para abrir el turno';

  @override
  String get cashOpen => 'Abrir turno';

  @override
  String cashFloatDiffers(String amount) {
    return 'El fondo no coincide con el último cierre ($amount)';
  }

  @override
  String cashShiftOpen(String date, String name) {
    return 'Turno abierto el $date por $name';
  }

  @override
  String cashFloatLine(String amount) {
    return 'Fondo: $amount';
  }

  @override
  String get cashIn => 'Entrada';

  @override
  String get cashOut => 'Salida';

  @override
  String get cashOpenDrawer => 'Abrir cajón';

  @override
  String get cashClose => 'Cerrar turno';

  @override
  String get cashBlindHint =>
      'Cuenta el efectivo del cajón. El sistema muestra lo esperado después de confirmar.';

  @override
  String get cashConfirmCount => 'Confirmar conteo';

  @override
  String get cashConfirmTitle => '¿Confirmar el conteo?';

  @override
  String cashConfirmBody(String amount) {
    return 'Contaste $amount. Después de confirmar, el conteo no se puede cambiar.';
  }

  @override
  String get cashExpected => 'Esperado';

  @override
  String get cashCounted => 'Contado';

  @override
  String get cashDifference => 'Diferencia';

  @override
  String get cashFloat => 'Fondo de caja';

  @override
  String get cashFlagged =>
      'Esta diferencia queda marcada para el dueño y necesita una nota';

  @override
  String get cashSeeZ => 'Ver corte Z';

  @override
  String get cashNoteForDifference => 'Nota sobre la diferencia';

  @override
  String get cashFinishClose => 'Terminar cierre';

  @override
  String get cashPastShifts => 'Cortes anteriores';

  @override
  String cashPastShift(int number) {
    return 'Corte Z $number';
  }

  @override
  String cashCountTotal(String amount) {
    return 'Total: $amount';
  }

  @override
  String get cashAmount => 'Monto';

  @override
  String get cashAmountInvalid => 'Escribe un monto válido';

  @override
  String get cashReasonRequired => 'Elige un motivo';

  @override
  String get cashNoteRequired => 'Escribe una nota';

  @override
  String get cashNote => 'Nota';

  @override
  String get cashApprovalNeeded =>
      'Sin la autorización de un gerente no se puede registrar';

  @override
  String get cashReasonChangeFund => 'Fondo de cambio';

  @override
  String get cashReasonSupplier => 'Pago a proveedor';

  @override
  String get cashReasonBankDrop => 'Depósito al banco';

  @override
  String get cashReasonOther => 'Otro';

  @override
  String zTitle(String label) {
    return 'Corte Z $label';
  }

  @override
  String zOpened(String date, String name) {
    return 'Abrió: $date, $name';
  }

  @override
  String zClosed(String date, String name) {
    return 'Cerró: $date, $name';
  }

  @override
  String get zSaleCount => 'Ventas';

  @override
  String get zGross => 'Bruto';

  @override
  String get zDiscounts => 'Descuentos';

  @override
  String get zNet => 'Neto';

  @override
  String get zTaxes => 'Impuestos, netos de devoluciones';

  @override
  String zRefunds(int count) {
    return 'Devoluciones ($count)';
  }

  @override
  String zVoids(int count) {
    return 'Cancelaciones ($count)';
  }

  @override
  String get zPrepaid => 'Anticipos cobrados';

  @override
  String get zCashIn => 'Entradas de efectivo';

  @override
  String get zCashOut => 'Salidas de efectivo';

  @override
  String zNote(String note) {
    return 'Nota: $note';
  }

  @override
  String get printAction => 'Imprimir';

  @override
  String get printReprint => 'Reimprimir';

  @override
  String get printFailed => 'No se pudo imprimir. Revisa la impresora.';

  @override
  String get printerTitle => 'Impresora';

  @override
  String get prStateOk => 'Lista';

  @override
  String get prStateFailed => 'Revisar';

  @override
  String get prStateNone => 'Sin impresora';

  @override
  String prLastOk(String time) {
    return 'Última impresión: $time';
  }

  @override
  String get prNotTried => 'Aún no se ha impreso nada en esta sesión.';

  @override
  String get prFailedTitle => 'No se pudo imprimir';

  @override
  String get prReconnect => 'Reconectar y probar';

  @override
  String get prReconnecting => 'Reconectando…';

  @override
  String get prReconnectPrint => 'Reconectar e imprimir';

  @override
  String get prConfigure => 'Configurar impresora';

  @override
  String get prChange => 'Cambiar';

  @override
  String get prNoneBody =>
      'Esta caja no tiene impresora. Los tickets no se imprimen.';

  @override
  String prTestLine(String time) {
    return 'Prueba de conexión: $time';
  }

  @override
  String get prTipOn => '¿Está prendida y con luz?';

  @override
  String get prTipPaper => '¿Tiene papel y la tapa cerrada?';

  @override
  String get prTipBtOff => 'El Bluetooth de la tableta está apagado: préndelo.';

  @override
  String get prTipBtPermission =>
      'La app no tiene permiso de Bluetooth: dáselo en Ajustes de Android.';

  @override
  String get prTipBtNear =>
      '¿Está cerca de la tableta y vinculada en Bluetooth?';

  @override
  String get prTipNetwork =>
      'No encuentro la impresora en la red: ¿está conectada al mismo Wi-Fi o cable?';

  @override
  String get printerHost => 'Dirección IP';

  @override
  String get printerPort => 'Puerto';

  @override
  String get printerTest => 'Imprimir prueba';

  @override
  String get printerTestOk => 'Prueba enviada';

  @override
  String get printerTestPage =>
      'Prueba de impresora: Piña, café, jamón, ñ á é í ó ú \$12.50';

  @override
  String get saleNoShift => 'Abre un turno para vender';

  @override
  String get saleOpenShift => 'Ir a Caja';

  @override
  String get navShifts => 'Turnos';

  @override
  String get shiftsFlaggedOnly => 'Solo diferencias';

  @override
  String get shiftsEmpty => 'No hay turnos con estos filtros';

  @override
  String get shiftsForbidden =>
      'No tienes permiso para ver los turnos de esta sucursal';

  @override
  String get shiftsColZ => 'Corte';

  @override
  String get shiftsColOpened => 'Abierto';

  @override
  String get shiftsColCashier => 'Abrió';

  @override
  String get shiftsOpenStatus => 'Abierto';

  @override
  String get shiftsFlagged => 'Diferencia marcada';

  @override
  String get shiftsMovements => 'Movimientos de efectivo';

  @override
  String get shiftsNotes => 'Notas';

  @override
  String get shiftsAddNote => 'Agregar nota';

  @override
  String get shiftsNoteHint => 'Corrección o comentario. El conteo no cambia.';

  @override
  String get shiftsLoadMore => 'Cargar más';

  @override
  String get shiftsAllDates => 'Todas las fechas';

  @override
  String get auditSaleDiscountOverLimit => 'Descuento sobre el límite';

  @override
  String get auditSaleRefunded => 'Devolución';

  @override
  String get auditSaleVoided => 'Venta cancelada';

  @override
  String get auditSaleTicketDiscarded => 'Ticket descartado';

  @override
  String get auditCashShiftOpened => 'Turno abierto';

  @override
  String get auditCashMovement => 'Movimiento de efectivo';

  @override
  String get auditCashShiftClosed => 'Turno cerrado';

  @override
  String get auditCashVarianceFlagged => 'Diferencia de caja marcada';

  @override
  String get auditCashDrawerOpened => 'Cajón abierto sin venta';

  @override
  String get auditCashNoteAdded => 'Nota en turno';

  @override
  String get stockInventory => 'Inventario';

  @override
  String stockHowMany(String name) {
    return '¿Cuánto salió de $name?';
  }

  @override
  String stockTrays(int count) {
    return '$count charolas';
  }

  @override
  String stockProduced(String name, int count) {
    return '$count de $name registrados';
  }

  @override
  String stockOnHand(int count) {
    return 'En existencia: $count';
  }

  @override
  String get stockRecordWaste => 'Registrar merma';

  @override
  String get stockCount => 'Contar inventario';

  @override
  String get stockCountHint =>
      'Escribe las piezas que hay. Lo que dejes vacío no se cuenta.';

  @override
  String get stockWasteList => 'Para merma hoy';

  @override
  String stockLotLine(String date, int count) {
    return '$count piezas, hechas el $date';
  }

  @override
  String get stockConfirmWaste => 'Confirmar';

  @override
  String get stockByAge => 'Existencias';

  @override
  String stockAges(int fresh, int dayOld) {
    return 'Frescos: $fresh · Día anterior: $dayOld';
  }

  @override
  String get stockWasteIncomplete => 'Elige producto, piezas y motivo';

  @override
  String get stockProduct => 'Producto';

  @override
  String get stockUnits => 'Piezas';

  @override
  String get wasteReasonBurnt => 'Quemado';

  @override
  String get wasteReasonExpired => 'Caducado';

  @override
  String get wasteReasonDamaged => 'Dañado';

  @override
  String get wasteReasonUnsold => 'Sin vender';

  @override
  String saleDayOldOption(String name, int count) {
    return '$name día anterior ($count)';
  }

  @override
  String get saleDayOldTag => ' (día anterior)';

  @override
  String saleStockLow(String name) {
    return 'Quedan pocas piezas de $name según el sistema';
  }

  @override
  String get stockTransfers => 'Transferencias';

  @override
  String get stockWaste => 'Merma';

  @override
  String get stockEventProduction => 'Producción';

  @override
  String get stockEventSale => 'Venta';

  @override
  String get stockEventRefund => 'Devolución';

  @override
  String get stockEventWaste => 'Merma';

  @override
  String get stockEventTransferOut => 'Enviado a otra sucursal';

  @override
  String get stockEventTransferIn => 'Recibido de otra sucursal';

  @override
  String get stockEventCount => 'Ajuste por conteo';

  @override
  String stockCheckOk(String date) {
    return 'Revisión nocturna correcta: $date';
  }

  @override
  String stockCheckBad(int count) {
    return 'La revisión nocturna encontró $count diferencias';
  }

  @override
  String get stockEmpty => 'Todavía no hay movimientos de inventario';

  @override
  String get stockFresh => 'Frescos';

  @override
  String get stockDayOld => 'Día anterior';

  @override
  String get stockWasteDue => 'Para merma';

  @override
  String get stockTotal => 'Total';

  @override
  String get stockSendTransfer => 'Enviar a otra sucursal';

  @override
  String get stockNoTransfers => 'No hay transferencias';

  @override
  String get stockTransferFlagged => 'Lo recibido no coincide con lo enviado';

  @override
  String stockTransferLine(String from, String to) {
    return 'De $from a $to';
  }

  @override
  String stockTransferUnits(String name, String received, int sent) {
    return '$name: enviadas $sent, recibidas $received';
  }

  @override
  String get stockReceive => 'Recibir';

  @override
  String get stockReceiveHint =>
      'Escribe lo que llegó. Si no coincide, queda marcado.';

  @override
  String stockReceiveField(String name, int sent) {
    return '$name (enviadas $sent)';
  }

  @override
  String get stockTransferIncomplete =>
      'Elige dos sucursales y al menos un producto';

  @override
  String get stockNotEnough => 'No hay suficiente existencia para enviar';

  @override
  String get stockFromBranch => 'Sucursal que envía';

  @override
  String get stockToBranch => 'Sucursal que recibe';

  @override
  String stockTransferField(String name, int count) {
    return '$name (hay $count)';
  }

  @override
  String stockWasteTotal(String amount) {
    return 'Costo de la merma: $amount';
  }

  @override
  String get stockNoWaste => 'No hay merma registrada';

  @override
  String stockWasteLine(String reason, String date, int count) {
    return '$count piezas · $reason · $date';
  }

  @override
  String get catalogVariantCost => 'Costo (opcional)';

  @override
  String get catalogVariantTray => 'Piezas por charola (opcional)';

  @override
  String get navDayOld => 'Pan del día anterior';

  @override
  String get dayOldTitle => 'Reglas del día anterior';

  @override
  String get dayOldIntro =>
      'Cada producto puede bajar de precio después de unos días y pasar a merma después. Elige productos, o una categoría completa, y aplica la regla.';

  @override
  String get dayOldNoRule => 'Sin regla';

  @override
  String dayOldRuleText(String percent, int after) {
    return 'Al día $after: $percent menos';
  }

  @override
  String dayOldRuleWithWaste(String percent, int after, int waste) {
    return 'Al día $after: $percent menos · día $waste: merma';
  }

  @override
  String dayOldWasteOnly(int waste) {
    return 'Día $waste: merma';
  }

  @override
  String dayOldSelected(int count) {
    return '$count seleccionados';
  }

  @override
  String get dayOldSelectCategory => 'Toda la categoría';

  @override
  String get dayOldApply => 'Aplicar regla';

  @override
  String dayOldEditTitle(int count) {
    return 'Regla para $count productos';
  }

  @override
  String get dayOldAfterDays => 'Días para bajar de precio';

  @override
  String get dayOldPercent => 'Descuento (%)';

  @override
  String get dayOldWasteDays => 'Días para mandar a merma (opcional)';

  @override
  String get dayOldRemove => 'Quitar regla';

  @override
  String get dayOldInvalid =>
      'Los días y el descuento van juntos, y la merma va después del descuento';

  @override
  String get dayOldSaved =>
      'Regla guardada. Las cajas la reciben al sincronizar.';

  @override
  String get dayOldEmpty => 'No hay productos todavía';

  @override
  String get stockCosts => 'Costos';

  @override
  String get stockCostHint =>
      'El costo por pieza aparece en la merma. Déjalo vacío si aún no lo sabes.';

  @override
  String stockCostLabel(String name) {
    return 'Costo de $name';
  }

  @override
  String stockCostPrice(String price) {
    return 'Precio $price';
  }

  @override
  String get stockCostSaved => 'Costo guardado';

  @override
  String get receiptPaidFromBalance => 'Pagado con saldo del pedido';

  @override
  String get receiptBalance => 'Saldo';

  @override
  String get claimTitle => 'Comprobante de anticipo';

  @override
  String get claimPaid => 'Anticipo';

  @override
  String get ordersToday => 'Pedidos de hoy';

  @override
  String get ordersEmpty => 'No hay pedidos para hoy';

  @override
  String get ordersHandOver => 'Entregar';

  @override
  String get ordersHandedOver => 'Entregado';

  @override
  String get ordersPrepay => 'Abonar';

  @override
  String get ordersPrepayOther => 'Abonar a un cliente';

  @override
  String get ordersTakeOrder => 'Tomar pedido';

  @override
  String get ordersLowBalance => 'Saldo bajo';

  @override
  String ordersBalance(String amount) {
    return 'Saldo $amount';
  }

  @override
  String ordersLine(String name, int count) {
    return '$count × $name';
  }

  @override
  String ordersPrepayTitle(String name) {
    return 'Anticipo de $name';
  }

  @override
  String get ordersAmount => 'Monto';

  @override
  String ordersPrepaid(String amount) {
    return 'Anticipo de $amount registrado';
  }

  @override
  String get ordersSearchCustomer => 'Buscar cliente por nombre o teléfono';

  @override
  String get ordersNeedsServer =>
      'Se necesita conexión con el servidor para buscar clientes';

  @override
  String get ordersNoShift =>
      'Abre un turno para entregar pedidos o recibir anticipos';

  @override
  String get ordersForToday => 'Para pedidos de hoy';

  @override
  String get ordersPickupFailed => 'No se pudo registrar la entrega';

  @override
  String get ordersWeekdayLetters => 'L,M,M,J,V,S,D';

  @override
  String ordersOneOffOn(String date, String time) {
    return 'Para el $date a las $time';
  }

  @override
  String ordersStandingOn(String days, String time) {
    return '$days a las $time';
  }

  @override
  String get ordersActive => 'Activo';

  @override
  String get ordersPaused => 'En pausa';

  @override
  String get ordersEnded => 'Terminado';

  @override
  String get ordersEntryPayment => 'Anticipo';

  @override
  String get ordersEntryPickup => 'Entrega';

  @override
  String get ordersEntryMissed => 'No recogido';

  @override
  String get ordersEntryAdjustment => 'Devolución al saldo';

  @override
  String get ordersNewCustomer => 'Nuevo cliente';

  @override
  String get ordersNoCustomers => 'No hay clientes con esa búsqueda';

  @override
  String get ordersNameRequired => 'Escribe el nombre del cliente';

  @override
  String get ordersPhoneInUse => 'Ese teléfono ya es de otro cliente';

  @override
  String get ordersCustomerName => 'Nombre';

  @override
  String get ordersCustomerPhone => 'Teléfono (opcional)';

  @override
  String get ordersSkipDay => 'Saltar un día';

  @override
  String get ordersResume => 'Reanudar';

  @override
  String get ordersPause => 'Pausar';

  @override
  String get ordersEnd => 'Terminar';

  @override
  String get ordersOrders => 'Pedidos';

  @override
  String get ordersNewOrder => 'Nuevo pedido';

  @override
  String get ordersHistory => 'Movimientos del saldo';

  @override
  String get ordersFormIncomplete => 'Elige días, hora y al menos un producto';

  @override
  String get ordersStanding => 'Todas las semanas';

  @override
  String get ordersOneOff => 'Una sola vez';

  @override
  String ordersStartsOn(String date) {
    return 'Empieza el $date';
  }

  @override
  String ordersDate(String date) {
    return 'Fecha: $date';
  }

  @override
  String get ordersPickupTime => 'Hora de entrega (HH:MM)';

  @override
  String get ordersChargeMissed => 'Cobrar si no lo recogen';

  @override
  String get ordersProducts => 'Productos';

  @override
  String ordersQuantityOf(String name, String price) {
    return '$name ($price)';
  }

  @override
  String ordersScheduleStatus(String schedule, String status) {
    return '$schedule · $status';
  }

  @override
  String get reportsDashboard => 'Resumen';

  @override
  String get reportsSales => 'Ventas';

  @override
  String get reportsStock => 'Inventario';

  @override
  String get reportsBalances => 'Saldos de clientes';

  @override
  String reportsRange(String from, String to) {
    return '$from a $to';
  }

  @override
  String reportsExported(String name) {
    return 'Archivo listo: $name';
  }

  @override
  String get reportsNoCompare => 'Sin datos de la semana pasada';

  @override
  String reportsVsLastWeek(String change) {
    return '$change contra el mismo día de la semana pasada';
  }

  @override
  String reportsDayOf(String date) {
    return 'Día $date';
  }

  @override
  String get reportsNetSales => 'Venta neta';

  @override
  String get reportsTickets => 'Tickets';

  @override
  String get reportsAverageTicket => 'Ticket promedio';

  @override
  String get reportsRefunds => 'Devoluciones';

  @override
  String get reportsWaste => 'Merma';

  @override
  String reportsUnits(int count) {
    return '$count piezas';
  }

  @override
  String get reportsPrepaid => 'Anticipos cobrados';

  @override
  String get reportsFlaggedShifts => 'Cortes con diferencia';

  @override
  String get reportsCustomersOwing => 'Clientes con saldo en contra';

  @override
  String get reportsByHour => 'Venta por hora';

  @override
  String get reportsLast14Days => 'Últimos 14 días';

  @override
  String get reportsTopProducts => 'Más vendidos';

  @override
  String get reportsByBranch => 'Por sucursal';

  @override
  String reportsTicketsCount(int count) {
    return '$count tickets';
  }

  @override
  String get reportsExportExcel => 'Excel';

  @override
  String get reportsExportPdf => 'PDF';

  @override
  String get reportsExportCsv => 'CSV';

  @override
  String get reportsByDay => 'Día';

  @override
  String get reportsHour => 'Hora';

  @override
  String get reportsTill => 'Caja';

  @override
  String get reportsCashier => 'Cajero';

  @override
  String get reportsProduct => 'Producto';

  @override
  String get reportsTaxRate => 'Impuesto';

  @override
  String get reportsGroupBy => 'Agrupar por';

  @override
  String get reportsBase => 'Base';

  @override
  String get reportsTax => 'Impuesto';

  @override
  String get reportsNet => 'Vendido';

  @override
  String get reportsTotal => 'Total';

  @override
  String get reportsProduced => 'Producido';

  @override
  String get reportsSold => 'Vendido';

  @override
  String get reportsWasteCost => 'Costo de merma';

  @override
  String get reportsOnHand => 'Existencia al cierre';

  @override
  String get ovenOff => 'El servicio de horno está apagado en esta sucursal';

  @override
  String get ovenCounter => 'Mostrador';

  @override
  String get ovenBoard => 'Horno';

  @override
  String get ovenNewDish => 'Recibir platillo';

  @override
  String get ovenReadyToCall => 'Listos para avisar al cliente';

  @override
  String get ovenNoneReady => 'Ningún platillo listo todavía';

  @override
  String get ovenWaiting => 'En espera o en el horno';

  @override
  String get ovenHandOver => 'Entregar';

  @override
  String ovenChargeAndHandOver(String amount) {
    return 'Cobrar $amount y entregar';
  }

  @override
  String ovenPickedUp(String tag, String name) {
    return 'Entregado: ficha $tag, $name';
  }

  @override
  String get ovenInOven => 'En el horno';

  @override
  String get ovenReceived => 'Recibido';

  @override
  String get ovenTagLabel => 'Número de ficha';

  @override
  String get ovenDescription => 'Platillo y recipiente';

  @override
  String get ovenWeightKg => 'Peso (kg)';

  @override
  String ovenRequestedAt(String time) {
    return 'Lo quiere a las $time';
  }

  @override
  String ovenFeeLine(String base, String perKg, String fee) {
    return '$base + $perKg/kg = $fee';
  }

  @override
  String get ovenPayNow => 'Cobrar ahora';

  @override
  String get ovenIncomplete =>
      'Escribe nombre, elige el platillo y escribe el peso (hasta 100 kg)';

  @override
  String get ovenSave => 'Recibir';

  @override
  String get ovenQueueEmpty => 'No hay platillos en espera';

  @override
  String get ovenToOven => 'Al horno';

  @override
  String get ovenMarkReady => 'Listo';

  @override
  String get ovenClaimTitle => 'Servicio de horno';

  @override
  String ovenTag(String tag) {
    return 'Ficha $tag';
  }

  @override
  String ovenDishWeight(String name, String kg) {
    return '$name, $kg kg';
  }

  @override
  String ovenRequested(String time) {
    return 'Para: $time';
  }

  @override
  String ovenReadyAt(String time) {
    return 'Listo a las $time';
  }

  @override
  String get ovenFeePaid => 'Pagado';

  @override
  String get ovenFeeDue => 'Por pagar';

  @override
  String get ovenSettingsTitle => 'Servicio de horno';

  @override
  String get ovenSettingsIntro =>
      'Los clientes traen su platillo para hornearlo. El cobro es una base más un precio por kilo, según el tipo de platillo, y se registra como una venta con su ticket e impuestos.';

  @override
  String get ovenBranches => 'Sucursales que reciben platillos';

  @override
  String get ovenFees => 'Tipos de platillo y cobro';

  @override
  String get ovenFeesEmpty =>
      'Aún no hay tipos de platillo. Agrega uno, por ejemplo Pavo o Pierna.';

  @override
  String ovenFeeRuleText(String base, String perKg, String oneKg) {
    return '$base + $perKg por kilo · 1 kg = $oneKg';
  }

  @override
  String get ovenFeeOff => 'Apagado';

  @override
  String get ovenFeeAdd => 'Agregar tipo de platillo';

  @override
  String get ovenFeeEdit => 'Cambiar tipo de platillo';

  @override
  String get ovenFeeName => 'Nombre (por ejemplo Pavo)';

  @override
  String get ovenFeeBase => 'Cobro base (\$)';

  @override
  String get ovenFeePerKg => 'Precio por kilo (\$)';

  @override
  String get ovenFeeIva => 'IVA';

  @override
  String get ovenFeeActive => 'Disponible en caja';

  @override
  String ovenFeeExample(String oneKg, String threeKg) {
    return '1 kg cuesta $oneKg · 3 kg cuestan $threeKg';
  }

  @override
  String get ovenFeeIncomplete =>
      'Escribe nombre, cobro base, precio por kilo e IVA';

  @override
  String get ovenFeeSaved => 'Tipo de platillo guardado';

  @override
  String get ovenBadPhone => 'Revisa el teléfono: de 7 a 20 números';

  @override
  String ovenReceivedTag(String tag, String name) {
    return 'Recibido: ficha $tag, $name';
  }

  @override
  String ovenReadyLine(String description, String time, String phone) {
    return '$description\nListo a las $time $phone';
  }

  @override
  String ovenBoardLine(String name, String kg, String time) {
    return '$name · $kg kg · para las $time';
  }

  @override
  String ovenFeeIvaOption(String name, String percent) {
    return '$name ($percent)';
  }

  @override
  String get navGroupGeneral => 'General';

  @override
  String get navGroupOperations => 'Operación';

  @override
  String get navGroupCatalog => 'Catálogo';

  @override
  String get navGroupAdmin => 'Administración';

  @override
  String get catalogOptionKind => 'Las variantes son';

  @override
  String get catalogOptionFlavor => 'Sabor';

  @override
  String get catalogOptionSize => 'Tamaño';

  @override
  String get catalogOptionFilling => 'Relleno';

  @override
  String get catalogOptionPresentation => 'Presentación';

  @override
  String get catalogOptionOther => 'Otra opción';

  @override
  String get catalogOptionKindHint =>
      'En caja se eligen varios a la vez: 3 de vainilla y 2 de chocolate en un solo paso.';

  @override
  String get catalogVariantPhoto =>
      'Foto de esta variante (opcional; si no, se usa la del producto)';

  @override
  String get saleOptionQuestionFlavor => '¿Qué sabor?';

  @override
  String get saleOptionQuestionSize => '¿Qué tamaño?';

  @override
  String get saleOptionQuestionFilling => '¿Qué relleno?';

  @override
  String get saleOptionQuestionPresentation => '¿Qué presentación?';

  @override
  String get saleOptionQuestionOther => 'Elige una opción';

  @override
  String saleOptionQuestionSeveral(String question) {
    return '$question Puedes elegir varios.';
  }

  @override
  String get saleOptionNoneYet => 'Toca un sabor para sumarlo';

  @override
  String saleOptionSummary(int count, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count piezas',
      one: '1 pieza',
    );
    return '$_temp0 · $total';
  }

  @override
  String saleOptionAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Agregar $count',
      one: 'Agregar 1',
      zero: 'Agregar',
    );
    return '$_temp0';
  }

  @override
  String get ovenContainerFoil => 'Charola de aluminio';

  @override
  String get ovenContainerGlass => 'Refractario';

  @override
  String get ovenContainerClay => 'Cazuela de barro';

  @override
  String get ovenContainerPot => 'Olla';

  @override
  String get ovenContainerBag => 'Bolsa para horno';

  @override
  String get ovenContainerLabel => 'Recipiente';

  @override
  String get ovenLid => 'Trae tapa';

  @override
  String get ovenLidShort => 'trae tapa';

  @override
  String get ovenTagNextFree => 'Siguiente libre';

  @override
  String ovenTagNextFreeIn(String branch) {
    return 'Siguiente libre en $branch';
  }

  @override
  String ovenTagTaken(String tag) {
    return 'La ficha $tag ya está en el horno';
  }

  @override
  String get ovenTagChange => 'Cambiar';

  @override
  String get ovenCustomerLabel => 'Nombre del cliente *';

  @override
  String get ovenPhoneLabel => 'Teléfono (para avisarle)';

  @override
  String get ovenPickupAt => 'Lo recoge a las';

  @override
  String get ovenTimeOther => 'Otra';

  @override
  String get ovenWhatDish => '¿Qué trae?';

  @override
  String get ovenOther => 'Otro';

  @override
  String get ovenOtherHint => 'Escribe el platillo, p. ej. Lechón, Costillas';

  @override
  String get ovenChargeAs => 'Cobrar como';

  @override
  String ovenRuleRate(String base, String perKg) {
    return '$base + $perKg/kg';
  }

  @override
  String get ovenNotesLabel => 'Observaciones';

  @override
  String get ovenNotesHint => 'Indicaciones del cliente';

  @override
  String get ovenNoteSeasoned => 'Ya viene sazonado';

  @override
  String get ovenNoteWellDone => 'Bien dorado';

  @override
  String get ovenNoteCover => 'Tapar con aluminio';

  @override
  String get ovenNoteFragile => 'Recipiente frágil';

  @override
  String ovenNotesLine(String notes) {
    return 'Obs.: $notes';
  }

  @override
  String get ovenFeePending =>
      'Elige el platillo y escribe el peso para ver el cobro';

  @override
  String ovenReceiveAndPrint(String tag) {
    return 'Recibir e imprimir ficha $tag';
  }

  @override
  String ovenBoardLineNotes(String line, String notes) {
    return '$line\nObs.: $notes';
  }

  @override
  String get catalogUntitledProduct => 'Producto sin nombre';

  @override
  String get catalogSoldAtTill => 'Se vende en caja';

  @override
  String get catalogPhotoChange => 'Cambiar foto';

  @override
  String get catalogPhotoRemoveShort => 'Quitar';

  @override
  String get catalogPhotoHint =>
      'JPG, PNG o WebP de hasta 5 MB. Se ve en la caja y en el catálogo.';

  @override
  String get catalogTaxesHint => 'El precio de venta ya los incluye.';

  @override
  String get catalogTillPreview => 'Así se ve en la caja';

  @override
  String get catalogGeneral => 'Información general';

  @override
  String get catalogPricesTitle => 'Presentaciones y precios';

  @override
  String get catalogPricesHint =>
      'Cada fila es lo que el cajero elige en la caja.';

  @override
  String get catalogCostShort => 'Costo';

  @override
  String get catalogMargin => 'Margen';

  @override
  String catalogMarginValue(String percent) {
    return '$percent%';
  }

  @override
  String get catalogVariantDetails => 'Detalles';

  @override
  String catalogVariantDetailsOf(String name) {
    return 'Detalles de “$name”';
  }

  @override
  String get catalogVariantDetailsNew => 'Detalles de la nueva fila';

  @override
  String get catalogDayOldHint =>
      'Baja el precio solo y lo manda a merma. Déjalo vacío si no aplica.';

  @override
  String get catalogDayOldAfter => 'Después de';

  @override
  String get catalogDayOldLower => 'días, bajar';

  @override
  String get catalogDayOldThen => '· A los';

  @override
  String get catalogDayOldToWaste => 'días, a merma.';

  @override
  String get catalogDayOldClear => 'Quitar regla';

  @override
  String get catalogDayOldToday => 'Hoy';

  @override
  String catalogDayOldDiscountDay(int days, String percent) {
    return 'Día $days · −$percent%';
  }

  @override
  String catalogDayOldWasteDay(int days) {
    return 'Día $days';
  }

  @override
  String get catalogDayOldWasteLabel => 'Merma';

  @override
  String get catalogPercentSuffix => '%';

  @override
  String get catalogUnsaved => 'Cambios sin guardar';

  @override
  String get catalogSaveChanges => 'Guardar cambios';

  @override
  String get catalogCreateProduct => 'Crear producto';

  @override
  String get prodTabMake => 'Producir';

  @override
  String get prodTabHistory => 'Historial';

  @override
  String get prodBakedToday => 'Horneado hoy';

  @override
  String prodBakedTodaySub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count registros',
      one: '1 registro',
    );
    return 'piezas · $_temp0';
  }

  @override
  String get prodLow => 'Por agotarse';

  @override
  String prodLowSub(int count) {
    return 'productos con $count o menos';
  }

  @override
  String get prodOrders => 'Pedidos para hoy';

  @override
  String prodOrdersSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count productos',
      one: '1 producto',
    );
    return 'piezas de $_temp0';
  }

  @override
  String get prodSearch => 'Buscar producto';

  @override
  String get prodOnlyLow => 'Solo por agotarse';

  @override
  String prodInCase(int count) {
    return 'Vitrina $count';
  }

  @override
  String prodLeft(int count) {
    return 'Quedan $count';
  }

  @override
  String get prodSoldOut => 'Agotado';

  @override
  String prodOrderBadge(int count) {
    return 'Pedido $count';
  }

  @override
  String prodTodayPlus(int count) {
    return 'Hoy +$count';
  }

  @override
  String prodLast(String amount) {
    return 'Último: $amount';
  }

  @override
  String get prodLastNone => 'Último: —';

  @override
  String prodPieces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count piezas',
      one: '1 pieza',
    );
    return '$_temp0';
  }

  @override
  String prodQtyUnit(String qty, String unit) {
    return '$qty $unit';
  }

  @override
  String prodInCaseLine(int onHand, int today) {
    return 'En vitrina $onHand · hoy ya se hornearon $today';
  }

  @override
  String get prodCountIn => '¿En qué lo cuentas?';

  @override
  String get prodPieceUnit => 'Piezas';

  @override
  String get prodLess => 'Uno menos';

  @override
  String get prodMore => 'Uno más';

  @override
  String get prodErase => 'Borrar';

  @override
  String prodEquals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count piezas',
      one: '1 pieza',
    );
    return '= $_temp0';
  }

  @override
  String get prodEqualsRest => ' entran a la vitrina con fecha de hoy.';

  @override
  String get prodNote => 'Nota (opcional)';

  @override
  String get prodNoteHint => 'Ej. salió quemada una orilla, se apartaron 2';

  @override
  String get prodTypeNumber => 'O teclea el número';

  @override
  String get prodTip =>
      '¿Solo salieron 14? Elige Piezas y teclea 14. Las unidades (charola, rejilla…) se configuran en el catálogo de cada producto.';

  @override
  String get prodUndoHint =>
      'Se puede deshacer durante 5 minutos desde Historial.';

  @override
  String prodRegister(String amount, int pieces) {
    return 'Registrar $amount · $pieces piezas';
  }

  @override
  String prodRegisterPieces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count piezas',
      one: '1 pieza',
    );
    return 'Registrar $_temp0';
  }

  @override
  String get prodToday => 'Hoy';

  @override
  String get prodYesterday => 'Ayer';

  @override
  String get prodPickDate => 'Elegir fecha';

  @override
  String get prodAllBakers => 'Panadero: todos';

  @override
  String get prodAllProducts => 'Producto: todos';

  @override
  String prodLogTitle(String date) {
    return 'Registros del $date';
  }

  @override
  String prodLogCount(int count, int pieces) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count registros',
      one: '1 registro',
    );
    return '$_temp0 · $pieces piezas';
  }

  @override
  String prodEntryRest(String amount, String who) {
    return ' · $amount · $who';
  }

  @override
  String prodNoteLine(String note) {
    return 'Nota: $note';
  }

  @override
  String prodUndoneBy(String name) {
    return 'Deshecho por $name';
  }

  @override
  String prodCorrectedBy(String name, String reason) {
    return 'Corregido por $name: «$reason»';
  }

  @override
  String get prodPending => 'Sin enviar al servidor';

  @override
  String prodPiecesPlus(int count) {
    return '+$count pzas';
  }

  @override
  String prodUndo(int minutes) {
    return 'Deshacer · $minutes min';
  }

  @override
  String get prodCorrect => 'Corregir';

  @override
  String get prodByProduct => 'Por producto';

  @override
  String get prodProduct => 'Producto';

  @override
  String get prodBaked => 'Horneado';

  @override
  String get prodSold => 'Vendido';

  @override
  String get prodRules => 'Reglas';

  @override
  String get prodRule1 =>
      '• Cada quien puede deshacer su registro durante 5 minutos.';

  @override
  String get prodRule2 =>
      '• Después, solo el gerente corrige, con motivo; el cambio queda marcado y en auditoría.';

  @override
  String get prodOffline =>
      'Sin conexión: solo se ven los registros de esta caja que aún no se envían.';

  @override
  String get prodNoEntries => 'No hay registros este día';

  @override
  String get prodCorrectTitle => 'Corregir registro';

  @override
  String prodCorrectBody(int pieces, String name) {
    return 'Se quitarán $pieces piezas de $name del inventario. Si la cantidad era otra, regístrala de nuevo en Producir.';
  }

  @override
  String get prodReason => 'Motivo *';

  @override
  String get prodRemove => 'Quitar registro';

  @override
  String get catalogUnits => 'Unidades de producción';

  @override
  String get catalogUnitsHint =>
      'Cómo cuentan los panaderos lo que sale del horno. Al registrar producción eligen una de estas o piezas sueltas.';

  @override
  String get catalogBakeUnitPiece => 'Pieza · 1';

  @override
  String get catalogUnitAlways => 'Siempre disponible';

  @override
  String get catalogUnitNameHint => 'Ej. Charola, Rejilla, Bolsa de 10';

  @override
  String get catalogUnitPiecesSuffix => 'pzas';

  @override
  String get catalogUnitDefault => 'La que aparece elegida';

  @override
  String get catalogUnitRemove => 'Quitar unidad';

  @override
  String get catalogUnitAdd => 'Agregar unidad';

  @override
  String get catalogUnitsToCategory => 'Aplicar a toda la categoría';

  @override
  String get catalogUnitsInvalid =>
      'Revisa las unidades: cada una lleva nombre, de 2 a 1000 piezas, sin repetir y sin llamarse Pieza';

  @override
  String get invReasonBurntHint => 'Salió mal del horno';

  @override
  String get invReasonExpiredHint => 'Pasó su regla';

  @override
  String get invReasonDamagedHint => 'Se cayó o aplastó';

  @override
  String get invReasonUnsoldHint => 'Fin del día';

  @override
  String get invDueHint =>
      'Ya pasaron los días de su regla. Agrupado por producto.';

  @override
  String invConfirmAll(int count) {
    return 'Confirmar todo · $count';
  }

  @override
  String invConfirmN(int count) {
    return 'Confirmar $count';
  }

  @override
  String get invNothingDue => 'Nada para merma hoy';

  @override
  String invDueLine(int count, String days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count piezas',
      one: '1 pieza',
    );
    return '$_temp0 · hechas el $days';
  }

  @override
  String get invDueTapHint =>
      'Toca un producto para ver cada lote y confirmar solo algunos (si alguno ya se vendió).';

  @override
  String get invInCase => 'En vitrina';

  @override
  String invInCaseSub(int fresh, int dayOld) {
    return '$fresh frescas · $dayOld del día anterior';
  }

  @override
  String invDueSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count productos',
      one: '1 producto',
    );
    return 'piezas · $_temp0';
  }

  @override
  String get invDayOldSub => 'piezas con descuento';

  @override
  String get invWasteSub => 'Quemado, dañado, caducado…';

  @override
  String get invCountSub => 'Por categoría, con lo esperado';

  @override
  String invDueTag(int count) {
    return '$count para merma';
  }

  @override
  String get invDueLotsHint =>
      'Desmarca los lotes que ya no están (por ejemplo, si se vendieron).';

  @override
  String get invStepProduct => '1 · ¿Qué producto?';

  @override
  String get invStepReason => '2 · ¿Por qué?';

  @override
  String get invStepQty => '3 · ¿Cuántas piezas?';

  @override
  String invOfOnHand(int count) {
    return 'piezas de $count';
  }

  @override
  String get invAll => 'Todas';

  @override
  String invTooBig(int count) {
    return 'Más de $count piezas: pide al gerente que la registre.';
  }

  @override
  String invWasteSummary(String name, int count, String reason) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count piezas',
      one: '1 pieza',
    );
    return '$name · $_temp0 · $reason. Sale de las piezas más viejas.';
  }

  @override
  String get invOldestFirst => 'Se descuenta de las piezas más viejas primero';

  @override
  String invBigHint(int count) {
    return 'Más de $count piezas en una merma: solo el gerente.';
  }

  @override
  String invSaveWaste(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count piezas',
      one: '1 pieza',
    );
    return 'Registrar merma · $_temp0';
  }

  @override
  String invCatProgress(String name, int done, int total) {
    return '$name · $done/$total';
  }

  @override
  String get invNotCounted => 'Sin contar';

  @override
  String get invMatches => '✓ Cuadra';

  @override
  String invMissing(int count) {
    return 'Faltan $count';
  }

  @override
  String invExtra(int count) {
    return 'Sobran $count';
  }

  @override
  String invExpected(int count) {
    return 'Esperado $count';
  }

  @override
  String get invCounted => 'Contado';

  @override
  String invReviewTitle(int count, int diffs) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count productos contados',
      one: '1 producto contado',
    );
    String _temp1 = intl.Intl.pluralLogic(
      diffs,
      locale: localeName,
      other: '$diffs diferencias',
      one: '1 diferencia',
      zero: 'sin diferencias',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get invAllMatch => 'Todo cuadra con lo esperado.';

  @override
  String invDiffLine(int expected, int counted) {
    return 'esperado $expected · contado $counted';
  }

  @override
  String get invReviewHint =>
      'Al confirmar, el inventario queda como lo contaste y cada diferencia queda en auditoría.';

  @override
  String invCurrent(String name, int count) {
    return '$name · esperado $count';
  }

  @override
  String invTakeExpected(int count) {
    return '= $count';
  }

  @override
  String get invNext => 'Siguiente';

  @override
  String get invAllCats => 'Todo';

  @override
  String get invBlind => 'Conteo a ciegas';

  @override
  String invCountedOf(int done, int total) {
    return '$done de $total contados';
  }

  @override
  String get invBack => 'Volver';

  @override
  String get invConfirmCount => 'Confirmar conteo';

  @override
  String get invReview => 'Revisar diferencias';

  @override
  String get invAllBranches => 'Sucursal: todas';

  @override
  String get invPeriodToday => 'Hoy';

  @override
  String get invPeriodWeek => 'Últimos 7 días';

  @override
  String get invPeriodMonth => 'Últimos 30 días';

  @override
  String get invTabSummary => 'Resumen';

  @override
  String get invTabMoves => 'Movimientos';

  @override
  String get invTabCounts => 'Conteos';

  @override
  String get invKpiValue => 'Valor en vitrina';

  @override
  String get invKpiValueSub => 'a costo, lo que hay ahora';

  @override
  String invKpiValueMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count productos sin costo',
      one: '1 producto sin costo',
    );
    return 'a costo · $_temp0';
  }

  @override
  String get invKpiWaste => 'Merma del periodo';

  @override
  String invKpiWastePieces(int count) {
    return '$count piezas';
  }

  @override
  String invKpiWastePct(int count, String pct) {
    return '$count piezas · $pct% de lo horneado';
  }

  @override
  String invPieces(int count) {
    return '$count pzas';
  }

  @override
  String get invKpiCheck => 'Revisión nocturna';

  @override
  String get invCheckOk => '✓ Correcta';

  @override
  String get invByReason => 'Merma por motivo';

  @override
  String get invByReasonHint => 'Piezas en el periodo';

  @override
  String invTopWaste(String list) {
    return 'Más merma: $list';
  }

  @override
  String get invTransferFlagged => 'No coincide';

  @override
  String get invTransferOnTheWay => 'En camino';

  @override
  String get invTransferDone => 'Recibida';

  @override
  String get invLatestMoves => 'Últimos movimientos';

  @override
  String get invLevelsTitle => 'Existencias por producto';

  @override
  String get invOnlyDue => 'Solo con merma';

  @override
  String get invValue => 'Valor';

  @override
  String get invLevelsHint =>
      'Toca un producto para ver todos sus movimientos.';

  @override
  String get invCountsHint =>
      'Ajustes por conteo: cada diferencia que se confirmó al contar.';

  @override
  String get tuTitle => 'Turnos y cortes';

  @override
  String get tuSubtitle =>
      'Cada apertura y cierre de caja, con su corte Z y su diferencia';

  @override
  String get tuTabShifts => 'Turnos';

  @override
  String get tuTabDifferences => 'Diferencias';

  @override
  String get tuToday => 'Hoy';

  @override
  String get tuYesterday => 'Ayer';

  @override
  String get tuWeek => '7 días';

  @override
  String get tuMonth => 'Este mes';

  @override
  String get tuRange => 'Rango';

  @override
  String get tuAll => 'Todos';

  @override
  String get tuOpen => 'Abiertos';

  @override
  String get tuToReview => 'Por revisar';

  @override
  String get tuSearch => 'Cajero(a) o corte Z';

  @override
  String get tuKpiOpen => 'Cajas abiertas ahora';

  @override
  String get tuKpiOpenNone => 'Ninguna caja abierta';

  @override
  String tuKpiOpenSub(String branch, String time) {
    return '$branch · desde $time';
  }

  @override
  String get tuKpiSold => 'Vendido en los turnos';

  @override
  String tuKpiSoldSub(String shifts, String sales) {
    return '$shifts turnos · $sales ventas';
  }

  @override
  String get tuKpiNet => 'Diferencia neta';

  @override
  String tuKpiNetSub(String short, String over) {
    return 'faltantes $short · sobrantes $over';
  }

  @override
  String get tuKpiExact => 'Cortes exactos';

  @override
  String tuKpiExactValue(String exact, String total) {
    return '$exact de $total';
  }

  @override
  String tuKpiExactSub(String pending) {
    return '$pending por revisar';
  }

  @override
  String get tuStatusOpen => 'Abierto';

  @override
  String get tuStatusClosed => 'Cerrado';

  @override
  String get tuStatusReview => 'Por revisar';

  @override
  String get tuStatusReviewed => 'Revisado';

  @override
  String get tuColStatus => 'Estado';

  @override
  String get tuColCorte => 'Corte';

  @override
  String get tuColOpened => 'Abrió';

  @override
  String get tuColCashier => 'Cajero(a)';

  @override
  String get tuColSold => 'Vendido';

  @override
  String get tuColExpected => 'Esperado';

  @override
  String get tuColCounted => 'Contado';

  @override
  String get tuColDiff => 'Diferencia';

  @override
  String tuInProgress(String duration) {
    return 'en curso · $duration';
  }

  @override
  String tuClosesAt(String time, String duration) {
    return 'cierra $time · $duration';
  }

  @override
  String tuSalesCount(String count) {
    return '$count ventas';
  }

  @override
  String get tuNow => 'ahora';

  @override
  String tuDuration(String h, String m) {
    return '$h h $m m';
  }

  @override
  String tuTill(String number) {
    return 'Caja $number';
  }

  @override
  String tuBranchTill(String branch, String till) {
    return '$branch · $till';
  }

  @override
  String get tuHint =>
      'Toca un turno para ver su resumen. El turno abierto muestra lo que debería haber en caja en este momento.';

  @override
  String get tuPanelEmpty => 'Elige un turno para ver su resumen';

  @override
  String get tuShort => 'Faltan en caja';

  @override
  String get tuOver => 'Sobran en caja';

  @override
  String get tuExact => 'Cuadró exacto';

  @override
  String get tuShouldHave => 'Debería haber en caja ahora';

  @override
  String tuExpectedCounted(String expected, String counted) {
    return 'Esperado $expected · contado $counted';
  }

  @override
  String get tuFloat => 'Fondo inicial';

  @override
  String tuCashSales(String count) {
    return '+ Ventas en efectivo ($count)';
  }

  @override
  String get tuPrepaid => '+ Anticipos de pedidos';

  @override
  String get tuCashIn => '+ Entradas';

  @override
  String get tuCashOut => '− Salidas';

  @override
  String get tuCashRefunds => '− Devoluciones en efectivo';

  @override
  String get tuExpectedTotal => '= Esperado en caja';

  @override
  String get tuCounted => 'Contado';

  @override
  String get tuHintFloat =>
      'Pista: lo contado es igual al fondo. ¿Se retiró el efectivo antes de contar?';

  @override
  String tuWithinTolerance(String amount) {
    return 'Dentro de la tolerancia ($amount)';
  }

  @override
  String tuOverTolerance(String amount) {
    return 'Fuera de la tolerancia ($amount)';
  }

  @override
  String get tuReview => 'Revisar diferencia';

  @override
  String get tuOpenCorte => 'Ver corte completo';

  @override
  String get tuZTicket => 'Ticket del corte Z';

  @override
  String get tuOpenedBy => 'Abrió';

  @override
  String get tuClosedBy => 'Cerró';

  @override
  String get tuNetSale => 'Venta neta';

  @override
  String get tuStillOpen => 'Todavía abierto';

  @override
  String tuWhoAt(String name, String time) {
    return '$name · $time';
  }

  @override
  String tuFolios(String first, String last) {
    return 'Folios $first a $last';
  }

  @override
  String tuFloatOf(String amount) {
    return 'fondo $amount';
  }

  @override
  String tuAvgTicket(String amount) {
    return 'ticket promedio $amount';
  }

  @override
  String get tuCashSection => 'Cuadre de efectivo';

  @override
  String get tuPaymentsSection => 'Ventas por forma de pago';

  @override
  String get tuPayCash => 'Efectivo';

  @override
  String get tuPayPrepaid => 'Saldo a favor (pedidos)';

  @override
  String tuPaySales(String method, String count) {
    return '$method · $count ventas';
  }

  @override
  String get tuCountClose => 'Conteo al cierre';

  @override
  String get tuCountOpen => 'Conteo al abrir';

  @override
  String get tuDenomination => 'Denominación';

  @override
  String get tuPieces => 'Piezas';

  @override
  String get tuAmount => 'Importe';

  @override
  String get tuTotal => 'Total';

  @override
  String get tuTaxes => 'Impuestos';

  @override
  String tuTaxLine(String kind, String rate) {
    return '$kind $rate%';
  }

  @override
  String get tuTimeline => 'Línea de tiempo';

  @override
  String tuEvOpened(String name, String amount) {
    return 'Abrió $name · fondo $amount';
  }

  @override
  String tuEvClosed(String name, String amount) {
    return 'Cerró $name · contó $amount';
  }

  @override
  String tuEvRefund(String folio) {
    return 'Devolución · $folio';
  }

  @override
  String tuEvPrepaid(String name) {
    return 'Anticipo · $name';
  }

  @override
  String tuDiscountsLine(String discounts, String voids, String refunds) {
    return 'Descuentos $discounts · cancelaciones $voids · devoluciones $refunds';
  }

  @override
  String tuReviewTitle(String label) {
    return 'Revisar $label';
  }

  @override
  String tuReviewDiff(String label, String amount, String name) {
    return '$label · $amount · $name';
  }

  @override
  String get tuReviewWhat => '¿Qué pasó?';

  @override
  String get tuReasonCountError => 'Error de conteo';

  @override
  String get tuReasonWrongChange => 'Cambio mal dado';

  @override
  String get tuReasonWithdrawal => 'Retiro sin registrar';

  @override
  String get tuReasonOther => 'Otro';

  @override
  String get tuReviewNote => 'Nota';

  @override
  String get tuReviewNoteRequired =>
      'Escribe qué pasó: la diferencia pasa la tolerancia';

  @override
  String tuChargeStaff(String name) {
    return 'Descontar a $name (queda en su historial)';
  }

  @override
  String get tuMarkReviewed => 'Marcar como revisada';

  @override
  String get tuReviewAudit => 'Queda en Auditoría con tu nombre y la hora.';

  @override
  String tuReviewedBy(String name, String reason) {
    return 'Revisada por $name · $reason';
  }

  @override
  String get tuCharged => 'Descontada al cajero(a)';

  @override
  String get tuDiffByDay => 'Diferencia por día';

  @override
  String get tuShortLegend => 'faltante';

  @override
  String get tuOverLegend => 'sobrante';

  @override
  String tuQueue(String count) {
    return 'Por revisar ($count)';
  }

  @override
  String get tuReviewedList => 'Revisadas';

  @override
  String get tuByCashier => 'Por cajero(a)';

  @override
  String get tuShifts => 'Turnos';

  @override
  String get tuExactPct => 'Exactos';

  @override
  String get tuNet => 'Neto';

  @override
  String get tuNoPending => 'No hay diferencias por revisar';

  @override
  String get tuNoDifferences => 'Sin diferencias en este periodo';

  @override
  String get tuDay => 'Día';

  @override
  String get auditCashShiftReviewed => 'Diferencia de turno revisada';

  @override
  String tuDayDiff(String day, String amount) {
    return '$day · $amount';
  }

  @override
  String get ordersNewCustomerHint =>
      'Para apartados, pedidos y saldo a favor.';

  @override
  String get ordersCustomerNameLabel => 'Nombre *';

  @override
  String get ordersCustomerNameHint =>
      'Nombre o negocio, por ejemplo Fonda Mary';

  @override
  String get ordersCustomerPhoneLabel => 'Teléfono';

  @override
  String get ordersCustomerPhoneHint => '55 1234 5678';

  @override
  String get ordersCustomerRfcLabel => 'RFC (para factura)';

  @override
  String get ordersCustomerRfcHint => 'XAXX010101000';

  @override
  String get ordersCustomerNotesLabel => 'Notas';

  @override
  String get ordersCustomerNotesHint =>
      'Por ejemplo: recoge los sábados, sin azúcar';

  @override
  String get ordersPhoneInvalid => 'El teléfono debe tener de 7 a 20 dígitos';

  @override
  String get ordersRfcInvalid =>
      'Revisa el RFC: 12 o 13 caracteres, por ejemplo XAXX010101000';

  @override
  String get ordersCreateCustomer => 'Crear cliente';

  @override
  String get loginWhoIsServing => '¿Quién atiende?';

  @override
  String get loginTapNameHint => 'Toca tu nombre y escribe tu PIN';

  @override
  String get loginPinFor => 'PIN de';

  @override
  String get loginRefreshStaff => 'Actualizar personal';

  @override
  String loginFreshBaked(String product) {
    return 'Recién horneado: $product';
  }

  @override
  String get gridFresh => 'Frescos';

  @override
  String get gridDayOld => 'Día anterior';

  @override
  String get gridDayOldBanner =>
      'Solo productos con piezas del día anterior. El precio ya trae el descuento.';

  @override
  String get packTitle => 'Armar bolsas de pan frío';

  @override
  String get packTitleShort => 'Armar bolsas';

  @override
  String invPackSub(int size) {
    return 'Pan frío en bolsas de $size';
  }

  @override
  String get packSubtitle =>
      'Pan de días anteriores que sobró. Se pueden mezclar panes en una bolsa.';

  @override
  String get packAll => 'Poner todo en bolsas';

  @override
  String get packLess => 'Una menos';

  @override
  String get packMore => 'Una más';

  @override
  String packLeft(int count) {
    return 'Hay $count de días anteriores';
  }

  @override
  String get packChosen => 'Piezas elegidas';

  @override
  String packBags(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bolsas',
      one: '1 bolsa',
    );
    return '$_temp0';
  }

  @override
  String packBagOf(int size, String price) {
    return 'de $size piezas · $price cada una';
  }

  @override
  String packRest(int rest, int missing) {
    return 'Sobran $rest piezas. Agrega $missing más para otra bolsa, o quítalas.';
  }

  @override
  String packWaste(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count piezas que no van en bolsa se registran como merma (Sin vender).',
      one: '1 pieza que no va en bolsa se registra como merma (Sin vender).',
    );
    return '$_temp0';
  }

  @override
  String packWasteManager(int count, int limit) {
    return '$count piezas irían a merma. Más de $limit necesita al gerente o al dueño.';
  }

  @override
  String get packNote =>
      'Las piezas salen del pan más viejo primero y las bolsas quedan listas para vender en Caja, en la pestaña Pan frío. Funciona sin internet.';

  @override
  String packConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Armar $count bolsas',
      one: 'Armar 1 bolsa',
    );
    return '$_temp0';
  }

  @override
  String packOnlyWaste(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Registrar $count piezas como merma',
      one: 'Registrar 1 pieza como merma',
    );
    return '$_temp0';
  }

  @override
  String get packNothing =>
      'No hay pan de días anteriores para poner en bolsas.';

  @override
  String packDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se armaron $count bolsas',
      one: 'Se armó 1 bolsa',
      zero: 'Merma registrada',
    );
    return '$_temp0';
  }

  @override
  String get catalogBag => 'Bolsa de pan frío';

  @override
  String get catalogBagHint =>
      'Si lo activas, este producto es la bolsa de pan frío: en Caja el pan de días anteriores se vende solo en esta bolsa, y se arma en Producción › Inventario › Armar bolsas.';

  @override
  String get catalogBagOn => 'Este producto es una bolsa de pan frío';

  @override
  String get catalogBagPieces => 'Piezas por bolsa';

  @override
  String get catalogBagInvalid => 'Las piezas por bolsa van de 2 a 50.';

  @override
  String ltBagHint(int size) {
    return 'Bolsa de $size piezas. En Caja el pan de días anteriores se vende solo en esta bolsa; se arma en Producción › Inventario › Armar bolsas.';
  }

  @override
  String get stockEventPackOut => 'A bolsa de pan frío';

  @override
  String get stockEventPackIn => 'Bolsas armadas';

  @override
  String get gridBags => 'Pan frío';

  @override
  String get gridBagsBanner =>
      'El pan frío se vende solo en bolsa. Para armar más bolsas: Producción › Inventario › Armar bolsas.';

  @override
  String gridBagsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Quedan $count bolsas',
      one: 'Queda 1 bolsa',
    );
    return '$_temp0';
  }

  @override
  String gridDayOldLeft(int count) {
    return 'Quedan $count';
  }

  @override
  String saleQtyTitle(String name) {
    return '¿Cuántas piezas de $name?';
  }

  @override
  String saleQtyTitleDayOld(String name) {
    return '¿Cuántas piezas de $name del día anterior?';
  }

  @override
  String get saleQtyBackspace => 'Borrar último número';

  @override
  String receiptRfc(String rfc) {
    return 'RFC: $rfc';
  }

  @override
  String receiptPhone(String phone) {
    return 'Tel. $phone';
  }

  @override
  String receiptLineQty(int quantity, String name) {
    return '$quantity x $name';
  }

  @override
  String receiptUnitPrice(String price) {
    return '   @ $price c/u';
  }

  @override
  String receiptUnitDayOld(String price, String full) {
    return '   @ $price c/u · Día anterior (antes $full)';
  }

  @override
  String receiptItems(int count) {
    return 'Artículos: $count';
  }

  @override
  String get receiptCash => 'Efectivo';

  @override
  String get receiptThanks => '¡Gracias por su compra!';

  @override
  String get receiptPrinting => 'Imprimiendo ticket…';

  @override
  String get receiptPrinted => 'Ticket impreso';

  @override
  String get receiptNoPrinter => 'Sin impresora configurada';

  @override
  String receiptTotalLabel(String total) {
    return 'Total $total';
  }

  @override
  String get receiptChangeToGive => 'Cambio a entregar';

  @override
  String receiptCashReceived(String amount) {
    return 'Recibido en efectivo: $amount';
  }

  @override
  String receiptNewSaleIn(int seconds) {
    return 'Nueva venta ($seconds s)';
  }

  @override
  String get receiptStay => 'Quedarme en esta pantalla';

  @override
  String get cashCountBills => 'Billetes';

  @override
  String get cashCountCoins => 'Monedas';

  @override
  String get cashCountClear => 'Limpiar';

  @override
  String get cashCountByPieces => 'Contar billetes y monedas';

  @override
  String get cashCountTyped => 'Escribir el total';

  @override
  String get cashTypedLabel => 'Total en el cajón';

  @override
  String get tuCountTyped =>
      'Total escrito en la caja, sin desglose de billetes';

  @override
  String get pdTitle => 'Pedidos';

  @override
  String pdToday(String count) {
    return 'Hoy · $count';
  }

  @override
  String pdTomorrow(String count) {
    return 'Mañana · $count';
  }

  @override
  String pdLater(String count) {
    return 'Próximos · $count';
  }

  @override
  String get pdCustomers => 'Clientes';

  @override
  String get pdNew => 'Nuevo pedido';

  @override
  String get pdSearch => 'Cliente, teléfono o producto';

  @override
  String get pdLate => 'Atrasado';

  @override
  String pdLateCount(String count) {
    return 'Atrasados · $count';
  }

  @override
  String get pdPending => 'Por entregar';

  @override
  String pdPendingCount(String count) {
    return 'Por entregar · $count';
  }

  @override
  String get pdDone => 'Entregado';

  @override
  String pdDoneCount(String count) {
    return 'Entregados · $count';
  }

  @override
  String get pdNothing => 'No hay pedidos para este día';

  @override
  String get pdNoMatch => 'Ningún pedido coincide con la búsqueda';

  @override
  String get pdPickOne => 'Toca un pedido para ver el detalle';

  @override
  String pdDayTime(String day, String time) {
    return '$day · $time';
  }

  @override
  String get pdDayToday => 'Hoy';

  @override
  String get pdDayTomorrow => 'Mañana';

  @override
  String get pdDayYesterday => 'Ayer';

  @override
  String get pdBalanceFavor => 'Saldo a favor';

  @override
  String get pdToCollect => 'Por cobrar';

  @override
  String get pdTotal => 'Total';

  @override
  String get pdPaid => 'Pagado';

  @override
  String pdOwes(String amount) {
    return 'Debe $amount';
  }

  @override
  String pdFavor(String amount) {
    return 'Saldo a favor $amount';
  }

  @override
  String get pdHandOver => 'Entregar';

  @override
  String pdCollectAndHandOver(String amount) {
    return 'Cobrar $amount y entregar';
  }

  @override
  String get pdEditOrder => 'Editar pedido';

  @override
  String get pdEditCustomer => 'Editar';

  @override
  String pdNote(String note) {
    return 'Nota: $note';
  }

  @override
  String get pdOnce => 'Una vez';

  @override
  String pdWeekly(String days) {
    return 'Cada semana · $days';
  }

  @override
  String get pdWho => '¿Para quién es el pedido?';

  @override
  String pdNewCustomerNamed(String name) {
    return 'Cliente nuevo “$name”';
  }

  @override
  String get pdWhoHint =>
      'Busca por nombre o teléfono; no importan los acentos. Así no se crea el mismo cliente dos veces.';

  @override
  String get pdTypeToSearch => 'Escribe al menos 2 letras';

  @override
  String pdCustomerActions(String name) {
    return '¿Qué hacemos con $name?';
  }

  @override
  String get pdEditCustomerTitle => 'Editar cliente';

  @override
  String get pdSaveChanges => 'Guardar cambios';

  @override
  String pdWasNamed(String name) {
    return 'Antes: “$name”. Se corrige en sus pedidos y comprobantes nuevos.';
  }

  @override
  String get pdEditAudit =>
      'Queda en Auditoría quién lo cambió. El saldo y el historial no cambian.';

  @override
  String get pdStep1 => 'Paso 1 de 2 · Productos';

  @override
  String get pdStep2 => 'Paso 2 de 2 · Cuándo y anticipo';

  @override
  String get pdEditing => 'Editar pedido';

  @override
  String get pdNoChargeNow => 'No se cobra ahora; solo el anticipo, si lo hay';

  @override
  String get pdCancel => 'Cancelar';

  @override
  String get pdBack => 'Productos';

  @override
  String get pdCustomer => 'Cliente';

  @override
  String get pdChange => 'Cambiar';

  @override
  String pdPieces(String count) {
    return 'Pedido · $count piezas';
  }

  @override
  String get pdEmptyOrder => 'Toca los productos para agregarlos al pedido';

  @override
  String get pdAddNote => 'Nota para el pedido (dedicatoria, sin azúcar…)';

  @override
  String get pdNext => 'Siguiente: fecha y hora';

  @override
  String get pdRepeats => 'Se repite';

  @override
  String get pdDay => 'Día';

  @override
  String get pdWeekdays => 'Días';

  @override
  String get pdStartsDay => 'Empieza';

  @override
  String get pdTime => 'Hora de recoger';

  @override
  String get pdOtherTime => 'Otra hora…';

  @override
  String get pdOtherDate => 'Otra fecha';

  @override
  String get pdAdvance => 'Anticipo';

  @override
  String get pdNoAdvance => 'Sin anticipo';

  @override
  String pdHalf(String amount) {
    return '50% · $amount';
  }

  @override
  String pdAll(String amount) {
    return 'Todo · $amount';
  }

  @override
  String get pdOther => 'Otro';

  @override
  String get pdAdvanceHint => '± \$10 por toque, o escribe la cantidad';

  @override
  String get pdMissed => 'Si no viene';

  @override
  String get pdMissedCharge => 'Se cobra del saldo';

  @override
  String get pdMissedFree => 'No se cobra';

  @override
  String get pdSummary => 'Resumen';

  @override
  String get pdAdvanceToday => 'Anticipo hoy';

  @override
  String get pdPayOnPickup => 'Paga al recoger';

  @override
  String get pdSave => 'Guardar pedido';

  @override
  String pdSaveAndCharge(String amount) {
    return 'Guardar pedido y cobrar $amount';
  }

  @override
  String get pdSaveChangesOrder => 'Guardar cambios del pedido';

  @override
  String get pdSlipHint => 'Imprime el comprobante y abre el cajón.';

  @override
  String get pdNeedsServer =>
      'Se necesita conexión con el servidor para guardar el pedido';

  @override
  String get pdSaveFailed => 'No se pudo guardar el pedido. Intenta de nuevo.';

  @override
  String pdSaved(String when) {
    return 'Pedido guardado para $when';
  }

  @override
  String get pdIncomplete => 'Elige al menos un producto, el día y la hora';

  @override
  String get pdClockTitle => 'Hora de recoger';

  @override
  String get pdHour => 'Hora';

  @override
  String get pdMinute => 'Minutos';

  @override
  String get pdAccept => 'Aceptar';

  @override
  String pdWhenOnce(String day, String time) {
    return '$day · $time';
  }

  @override
  String pdWhenWeekly(String days, String time) {
    return '$days · $time';
  }

  @override
  String get pdWeekdayShort => 'lun,mar,mié,jue,vie,sáb,dom';

  @override
  String get ocTitle => 'Cambiar pedido';

  @override
  String get ocWhat => '¿Qué quieres hacer?';

  @override
  String get ocIsPaused => 'En pausa';

  @override
  String get ocEdit => 'Cambiar piezas u horario';

  @override
  String get ocEditSub => 'Productos, días y hora, desde una fecha.';

  @override
  String get ocEditSubOnce => 'Productos, día y hora.';

  @override
  String get ocEditTitle => 'Lo que lleva ahora';

  @override
  String get ocEditHintStanding =>
      'Abre el pedido para cambiarlo. Eliges desde qué día aplica; los pedidos de días anteriores no cambian.';

  @override
  String get ocEditHintOnce =>
      'Abre el pedido para cambiar productos, día u hora.';

  @override
  String get ocEditOpen => 'Abrir para cambiar';

  @override
  String get ocSkip => 'Saltar un día';

  @override
  String get ocSkipSub => '“Ese día no vengo”. No se cobra.';

  @override
  String get ocSkipTitle => '¿Qué días no viene?';

  @override
  String get ocSkipHint =>
      'Toca los días que se saltan. Toca otra vez para que vuelva.';

  @override
  String get ocSkipNoCharge => 'Esos días no se hace el pedido ni se cobra.';

  @override
  String get ocSkipSave => 'Guardar días';

  @override
  String get ocPickDays => 'Elige al menos un día.';

  @override
  String get ocPause => 'Pausar';

  @override
  String get ocPauseSub => 'Vacaciones: del … al …, y vuelve solo.';

  @override
  String get ocPauseTitle => 'Pausar el pedido';

  @override
  String get ocPauseFrom => 'Desde';

  @override
  String get ocPauseUntil => 'Hasta';

  @override
  String get ocPauseOpen => 'Hasta que avise';

  @override
  String ocPauseSummary(String from, String back) {
    return 'No se hace desde el $from. Vuelve solo el $back.';
  }

  @override
  String ocPauseSummaryOpen(String from) {
    return 'No se hace desde el $from hasta que lo reanuden.';
  }

  @override
  String get ocPauseSave => 'Pausar pedido';

  @override
  String get ocPausedTitle => 'Este pedido está en pausa';

  @override
  String ocPausedOpen(String from) {
    return 'En pausa desde el $from, sin fecha de regreso.';
  }

  @override
  String ocPausedRange(String from, String until) {
    return 'En pausa del $from al $until.';
  }

  @override
  String get ocResume => 'Reanudar pedido';

  @override
  String get ocCancel => 'Cancelar pedido';

  @override
  String get ocCancelSub => 'Termina para siempre. Queda en auditoría.';

  @override
  String get ocCancelTitle => 'Cancelar el pedido';

  @override
  String get ocCancelHint =>
      'Ya no se harán más pedidos. Los ya entregados no cambian.';

  @override
  String get ocReasonNoLonger => 'Ya no lo necesita';

  @override
  String get ocReasonClosed => 'Cerró el negocio';

  @override
  String get ocReasonMistake => 'Se capturó mal';

  @override
  String get ocReasonOther => 'Otro motivo';

  @override
  String get ocReasonHint => 'Detalle (opcional; obligatorio en “Otro motivo”)';

  @override
  String get ocReasonNeeded => 'Elige el motivo de la cancelación.';

  @override
  String ocCancelBalance(String amount) {
    return 'El cliente tiene $amount a favor. Ese saldo se queda para sus siguientes compras o pedidos.';
  }

  @override
  String get ocCancelSave => 'Cancelar pedido';

  @override
  String get pdApplyFrom => 'A partir de';

  @override
  String get pdApplyHint =>
      'Los pedidos antes de ese día se quedan como estaban.';

  @override
  String get navHistory => 'Historial';

  @override
  String get hiTitle => 'Historial de ventas';

  @override
  String get hiScopeShift => 'Mis ventas de este turno';

  @override
  String get hiScopeBranch => 'Toda la sucursal';

  @override
  String get hiThisBranch => 'Esta sucursal';

  @override
  String get hiRefresh => 'Actualizar';

  @override
  String get hiToday => 'Hoy';

  @override
  String get hiYesterday => 'Ayer';

  @override
  String get hiWeek => '7 días';

  @override
  String get hiSearch => 'Folio, producto, cajero o total';

  @override
  String get hiAllCashiers => 'Todos los cajeros';

  @override
  String get hiWithRefund => 'Con devolución';

  @override
  String get hiVoided => 'Canceladas';

  @override
  String get hiPrepaid => 'Pagadas con saldo';

  @override
  String get hiOffline => 'Sin conexión: solo se ven las ventas de esta caja.';

  @override
  String get hiSold => 'Vendido';

  @override
  String get hiTickets => 'Tickets';

  @override
  String get hiAverage => 'Ticket promedio';

  @override
  String get hiReturned => 'Devuelto';

  @override
  String get hiNoShift =>
      'No hay turno abierto. Abre la caja para ver tus ventas.';

  @override
  String get hiEmpty => 'Todavía no hay ventas.';

  @override
  String get hiPick => 'Elige un ticket para ver el detalle.';

  @override
  String get hiStatusPaid => 'Pagada';

  @override
  String get hiStatusVoided => 'Cancelada';

  @override
  String get hiStatusRefunded => 'Devuelta';

  @override
  String get hiStatusPartial => 'Devuelta parcial';

  @override
  String get hiColTime => 'Hora';

  @override
  String get hiColFolio => 'Folio';

  @override
  String get hiColCashier => 'Cajero';

  @override
  String get hiColProducts => 'Productos';

  @override
  String get hiColTotal => 'Total';

  @override
  String get hiColState => 'Estado';

  @override
  String hiItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count productos',
      one: '1 producto',
    );
    return '$_temp0';
  }

  @override
  String hiWhenWho(String when, String cashier) {
    return '$when · $cashier';
  }

  @override
  String get hiDetailFailed =>
      'No se pudo abrir el detalle. Revisa la conexión.';

  @override
  String hiLineReturned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count devueltas',
      one: '1 devuelta',
    );
    return '$_temp0';
  }

  @override
  String get hiDiscount => 'Descuento';

  @override
  String get hiPaidWith => 'Pago';

  @override
  String get hiCashGiven => 'Efectivo';

  @override
  String hiCashChange(String given, String change) {
    return '$given · cambio $change';
  }

  @override
  String get hiRefunded => 'Devuelto';

  @override
  String get hiReprint => 'Reimprimir ticket';

  @override
  String get hiRefund => 'Devolver';

  @override
  String get hiRefundHint =>
      'Devolver pide la aprobación del gerente si no tienes el permiso.';

  @override
  String get hiReprinted => 'Ticket reimpreso.';

  @override
  String get hiPrintFailed => 'No se pudo imprimir. Revisa la impresora.';

  @override
  String get hiCopy => '*** COPIA ***';

  @override
  String hiReprintedAt(String at) {
    return 'Reimpreso $at';
  }

  @override
  String get invViewCards => 'Tarjetas';

  @override
  String get invViewTable => 'Tabla';

  @override
  String get invDayOldShort => 'Día ant.';

  @override
  String get invColProduct => 'Producto';

  @override
  String get invColCategory => 'Categoría';

  @override
  String get invColTotal => 'Total';

  @override
  String get invColDue => 'Para merma';

  @override
  String get invColState => 'Estado';

  @override
  String get invFreshSub => 'a precio normal';

  @override
  String get invLots => 'Lotes';

  @override
  String get invNoLots => 'No hay lotes de este producto.';

  @override
  String get invLotBaked => 'Horneado';

  @override
  String get invLotLeft => 'Quedan';

  @override
  String get invLotSold => 'Vendido';

  @override
  String get invLotDue => 'Para merma';

  @override
  String invShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count piezas vendidas sin lote registrado',
      one: '1 pieza vendida sin lote registrado',
    );
    return '$_temp0';
  }

  @override
  String get ltSetupTitle => 'Usar sin servidor';

  @override
  String get ltBusinessSub =>
      'Los datos del negocio que salen en el ticket. Puedes cambiarlos después.';

  @override
  String get ltOwnerSub =>
      'El dueño entra con este PIN y da de alta a los demás.';

  @override
  String ltStepOf(int step, int total) {
    return 'Paso $step de $total';
  }

  @override
  String get ltTradeName => 'Nombre del negocio';

  @override
  String get ltTradeNameHint => 'Panadería …';

  @override
  String get ltBranchName => 'Nombre de la sucursal';

  @override
  String get ltBranchNameHint => 'Centro';

  @override
  String get ltAddress => 'Dirección (opcional)';

  @override
  String get ltPhone => 'Teléfono (opcional)';

  @override
  String get ltFooter => 'Mensaje al pie del ticket (opcional)';

  @override
  String get ltOwnerName => 'Nombre del dueño';

  @override
  String get ltPin => 'PIN (4 a 6 números)';

  @override
  String get ltPinAgain => 'Repite el PIN';

  @override
  String get ltPinRule => 'El PIN es de 4 a 6 números.';

  @override
  String get ltPinMismatch => 'Los PIN no coinciden.';

  @override
  String get ltOwnerHint =>
      'Guarda bien este PIN: sin servidor no hay forma de recuperarlo desde otro lugar.';

  @override
  String get ltRequired => 'Obligatorio';

  @override
  String get ltNext => 'Siguiente';

  @override
  String get ltFinish => 'Empezar a vender';

  @override
  String get ltBack => 'Atrás';

  @override
  String get ltUseServer => 'Tengo servidor';

  @override
  String get ltSetupFailed => 'No se pudo guardar. Intenta otra vez.';

  @override
  String get ltNoServerOption => '¿Sin servidor? Usar solo en esta tableta';

  @override
  String get ltNoServerOptionSub =>
      'Edición Light: una tableta, los datos se guardan aquí.';

  @override
  String get navAdmin => 'Administrar';

  @override
  String get ltPill => 'Light · en esta tableta';

  @override
  String get ltTabStaff => 'Empleados';

  @override
  String get ltTabBusiness => 'Negocio';

  @override
  String get rpMonth => 'Mes';

  @override
  String get rpSold => 'Vendido';

  @override
  String rpDiscounts(String amount) {
    return 'Descuentos $amount';
  }

  @override
  String get rpVoided => 'Canceladas';

  @override
  String get rpByProduct => 'Por producto';

  @override
  String get rpByCashier => 'Por cajero';

  @override
  String get rpByHour => 'Por hora';

  @override
  String get rpShifts => 'Cortes de caja';

  @override
  String get rpNoSales => 'No hay ventas en estas fechas.';

  @override
  String get rpNoShifts => 'No se cerró ningún turno en estas fechas.';

  @override
  String rpPieces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pzas',
      one: '1 pza',
    );
    return '$_temp0';
  }

  @override
  String rpHour(String hour) {
    return '$hour:00';
  }

  @override
  String rpShiftZ(int number) {
    return 'Corte Z $number';
  }

  @override
  String get rpShiftNoZ => 'Corte';

  @override
  String get rpExact => 'Cuadró';

  @override
  String rpVariance(String amount) {
    return 'Diferencia $amount';
  }

  @override
  String get ltRoleOwner => 'Dueño';

  @override
  String get ltRoleManager => 'Gerente';

  @override
  String get ltRoleCashier => 'Cajero';

  @override
  String get ltRoleBaker => 'Panadero';

  @override
  String get ltRoleOwnerHint =>
      'Todo: ventas, caja, empleados, productos y reportes';

  @override
  String get ltRoleManagerHint =>
      'Ventas, caja, devoluciones, descuentos y reportes';

  @override
  String get ltRoleCashierHint => 'Vende y abre o cierra su turno';

  @override
  String get ltStaffHint =>
      'Quien trabaja en esta tableta. Cada quien entra con su propio PIN.';

  @override
  String get ltStaffAdd => 'Agregar empleado';

  @override
  String get ltStaffEdit => 'Editar empleado';

  @override
  String ltStaffCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personas',
      one: '1 persona',
    );
    return '$_temp0';
  }

  @override
  String ltStaffYou(String name) {
    return '$name (tú)';
  }

  @override
  String get ltStaffName => 'Nombre';

  @override
  String get ltStaffRole => 'Puesto';

  @override
  String get ltStaffChangePin => 'Cambiar PIN';

  @override
  String get ltStaffRemove => 'Quitar';

  @override
  String ltStaffRemoveTitle(String name) {
    return '¿Quitar a $name?';
  }

  @override
  String get ltStaffRemoveBody =>
      'Ya no podrá entrar. Sus ventas pasadas se quedan con su nombre.';

  @override
  String get ltStaffLastOwner => 'Debe quedar al menos un dueño.';

  @override
  String get ltStaffSelf => 'No puedes quitarte a ti mismo.';

  @override
  String get ltBusinessTitle => 'Datos del negocio';

  @override
  String get ltBusinessHint =>
      'Así salen en el ticket. Lo que dejes vacío no se imprime.';

  @override
  String get ltLegalName => 'Razón social (opcional)';

  @override
  String get ltRfc => 'RFC (opcional)';

  @override
  String get ltBusinessSaved =>
      'Datos guardados. El próximo ticket ya los usa.';

  @override
  String get ltTabProducts => 'Productos';

  @override
  String get ltCategoryAdd => 'Nueva categoría';

  @override
  String get ltCategoryEdit => 'Editar categoría';

  @override
  String get ltCategoryName => 'Nombre de la categoría';

  @override
  String get ltCategory => 'Categoría';

  @override
  String get ltProductAdd => 'Nuevo producto';

  @override
  String get ltProductEdit => 'Editar producto';

  @override
  String get ltProductName => 'Nombre del producto';

  @override
  String ltProductCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count productos',
      one: '1 producto',
    );
    return '$_temp0';
  }

  @override
  String get ltNoProducts =>
      'Todavía no hay productos. Crea una categoría y agrega el primero.';

  @override
  String ltHiddenName(String name) {
    return '$name (oculta)';
  }

  @override
  String get ltOnSale => 'A la venta';

  @override
  String get ltHidden => 'Oculto en Ventas';

  @override
  String get ltShowInSales => 'Mostrar en Ventas';

  @override
  String get ltTax => 'Impuesto';

  @override
  String get ltIeps => 'Lleva IEPS';

  @override
  String get ltPresentations => 'Presentaciones y precios';

  @override
  String get ltPresentationsHint =>
      'Una sola si se vende igual; varias si cambia el sabor o el tamaño.';

  @override
  String get ltPresentationName => 'Presentación';

  @override
  String get ltPresentationAdd => 'Agregar presentación';

  @override
  String get ltPrice => 'Precio';

  @override
  String get ltPriceRule => 'Precio mayor a 0';

  @override
  String get ltTabBackup => 'Respaldo';

  @override
  String get bkTitle => 'Respaldo de la tableta';

  @override
  String get bkHint =>
      'Sin servidor, los datos viven solo en esta tableta. Guarda un respaldo al cerrar cada día en Google Drive, una memoria USB o tu correo. Se guarda cifrado con una contraseña.';

  @override
  String get bkSave => 'Guardar respaldo';

  @override
  String get bkRestore => 'Restaurar un respaldo';

  @override
  String get bkNever => 'Todavía no hay ningún respaldo. Guarda uno hoy.';

  @override
  String bkLast(String when) {
    return 'Último respaldo: $when';
  }

  @override
  String get bkSaved => 'Respaldo guardado.';

  @override
  String get bkNotSaved => 'No se guardó el respaldo.';

  @override
  String get bkPasswordNewTitle => 'Contraseña del respaldo';

  @override
  String get bkPasswordTitle => 'Contraseña del respaldo';

  @override
  String get bkPasswordHint =>
      'Sin esta contraseña nadie puede abrir el respaldo, ni nosotros. Anótala en un lugar seguro.';

  @override
  String get bkPassword => 'Contraseña';

  @override
  String get bkPasswordAgain => 'Repite la contraseña';

  @override
  String bkPasswordRule(int count) {
    return 'Al menos $count caracteres.';
  }

  @override
  String get bkPasswordMismatch => 'Las contraseñas no coinciden.';

  @override
  String get bkRestoreTitle => '¿Restaurar un respaldo?';

  @override
  String get bkRestoreWarning =>
      'Todo lo que hay en esta tableta se reemplaza por el respaldo: ventas, empleados y productos. Después todos vuelven a entrar con su PIN.';

  @override
  String get bkErrorPassword =>
      'La contraseña no es correcta o el archivo no es un respaldo.';

  @override
  String get bkErrorVersion =>
      'El respaldo es de una versión más nueva de la app. Actualiza la app primero.';

  @override
  String get bkErrorGeneric => 'No se pudo completar. Intenta otra vez.';

  @override
  String get bkRestoredSetup => 'Respaldo restaurado. Entra con tu PIN.';

  @override
  String get printerNetwork => 'Red (Wi-Fi o cable)';

  @override
  String get printerBluetooth => 'Bluetooth';

  @override
  String get printerSending => 'Enviando prueba…';

  @override
  String get printerTestAccents => '¿Ñandú? ¡Sí! Á É Í Ó Ú Ñ ü';

  @override
  String get printerTestCut => 'Si lees bien los acentos, todo está listo.';

  @override
  String get printerPaper => 'Ancho del papel';

  @override
  String get printerPaper80 => '80 mm';

  @override
  String get printerPaper58 => '58 mm';

  @override
  String get printerPaperHint =>
      'La mayoría usa 80 mm. Elige 58 mm si el rollo es angosto (32 letras por renglón).';

  @override
  String get printerCodePage => 'Acentos y ñ';

  @override
  String get printerCodePageHint =>
      'Si la prueba sale con símbolos raros, prueba otra opción.';

  @override
  String get printerCodePage1252 => 'Opción 1 (WPC1252, la más común)';

  @override
  String get printerCodePage850 => 'Opción 2 (PC850)';

  @override
  String get printerCodePage858 => 'Opción 3 (PC858)';

  @override
  String get btHint =>
      'Primero empareja la impresora en Ajustes de Android › Bluetooth (PIN común: 0000 o 1234). Después elígela aquí.';

  @override
  String get btNone => 'No hay impresoras emparejadas en esta tableta.';

  @override
  String get btRefresh => 'Buscar otra vez';

  @override
  String get btOff => 'El Bluetooth está apagado. Enciéndelo y busca otra vez.';

  @override
  String get btPermission =>
      'La app necesita permiso de Bluetooth. Acéptalo y busca otra vez.';

  @override
  String get btConnect =>
      'No se pudo conectar con la impresora. ¿Está encendida y cerca?';

  @override
  String get btUnavailable => 'Este equipo no tiene Bluetooth disponible.';

  @override
  String get btPickFirst => 'Elige una impresora primero.';

  @override
  String get ltRoleBakerHint =>
      'Registra lo que sale del horno y las mermas. Necesita Producción encendida en Negocio.';

  @override
  String get ltProductionTitle => 'Registrar producción en esta tableta';

  @override
  String get ltProductionHint =>
      'Muestra Producción e Inventario al dueño, al gerente y al panadero. Apágalo si con una sola tableta no da tiempo de registrar todo.';

  @override
  String get ltDemoLoad => 'Cargar datos de prueba';

  @override
  String get ltDemoLoading => 'Cargando datos de prueba…';

  @override
  String get ltDemoTitle => 'Datos de prueba listos';

  @override
  String get ltDemoBody =>
      'Se cargó una panadería de ejemplo con productos y una semana de ventas. Entra con cualquiera de estas personas:';

  @override
  String ltDemoPin(String pin) {
    return 'PIN $pin';
  }

  @override
  String get ltDemoGo => 'Ir a entrar';

  @override
  String get drPick => 'Fechas…';

  @override
  String get drQuick => 'Rápido';

  @override
  String get drLast7 => 'Últimos 7 días';

  @override
  String get drThisWeek => 'Esta semana';

  @override
  String get drLastWeek => 'Semana pasada';

  @override
  String get drThisMonth => 'Este mes';

  @override
  String get drLastMonth => 'Mes pasado';

  @override
  String get drLast30 => 'Últimos 30 días';

  @override
  String get drFrom => 'Desde';

  @override
  String get drTo => 'Hasta';

  @override
  String get drPrevMonth => 'Mes anterior';

  @override
  String get drNextMonth => 'Mes siguiente';

  @override
  String get drHint =>
      'Toca un día para empezar y otro para terminar. Los días futuros no se pueden elegir.';

  @override
  String drApply(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ver $count días',
      one: 'Ver 1 día',
      zero: 'Elige un día',
    );
    return '$_temp0';
  }

  @override
  String get ltSuggestions => 'Sugerencias:';

  @override
  String get ltSugSmall => 'Chico';

  @override
  String get ltSugLarge => 'Grande';

  @override
  String get ltSugSlice => 'Rebanada';

  @override
  String get ltIvaHint => 'Pan y pasteles: 0 %. Café y refrescos: 16 %.';

  @override
  String get ltIepsTitle => 'IEPS';

  @override
  String get ltIepsNo => 'No lleva';

  @override
  String get ltIepsHint => 'Botanas, galletas y bebidas azucaradas.';

  @override
  String get ltPriceLater =>
      'Puedes cambiar precios después; las ventas pasadas no cambian.';

  @override
  String get ltSaveNext => 'Guardar y agregar otro';

  @override
  String get ltPreview => 'Así se verá en Ventas';

  @override
  String get ltPreviewTap => 'Al tocarla';

  @override
  String get ltPreviewHint =>
      'El color viene de la categoría. Al tocarla en Ventas se elige la presentación.';

  @override
  String get ltPreviewOne =>
      'El color viene de la categoría. Con una sola presentación se agrega directo al ticket.';

  @override
  String get cashReasonPurchase => 'Compra de insumos';

  @override
  String get cashReasonPerson => 'Pago a una persona';

  @override
  String get cashReasonSafeDrop => 'Retiro a caja fuerte';

  @override
  String get cashReasonChangeReturn => 'Regreso de cambio';

  @override
  String get cashWhyOut => '¿Para qué sale el dinero?';

  @override
  String get cashWhyIn => '¿Para qué entra el dinero?';

  @override
  String get cashHintPurchase => 'Vasos, bolsas, gas, limpieza';

  @override
  String get cashHintPerson => 'Ayudante, reparto, propina';

  @override
  String get cashHintSupplier => 'Harina, huevo, leche';

  @override
  String get cashHintSafeDrop => 'Bajar el efectivo del cajón';

  @override
  String get cashHintBankDrop => 'Lo lleva el encargado';

  @override
  String get cashHintChangeFund => 'Monedas y billetes para cambio';

  @override
  String get cashHintChangeReturn => 'Regresa cambio que se prestó';

  @override
  String get cashHintOther => 'Hay que escribir qué pasó';

  @override
  String get cashWhatBought => '¿Qué se compró?';

  @override
  String get cashWhatHappened => '¿Qué pasó?';

  @override
  String get cashDetailOptional => 'Detalle (opcional)';

  @override
  String get cashWhatBoughtHint => 'Por ejemplo: vasos y tapas, 2 paquetes';

  @override
  String get cashPersonHint => 'Por ejemplo: reparto de pedidos';

  @override
  String get cashWhoPaid => '¿A quién se le pagó?';

  @override
  String get cashWhoPaidOptional => '¿A quién se le pagó? (opcional)';

  @override
  String get cashWhoHint => 'Nombre de la persona o del negocio';

  @override
  String get cashUsedBefore => 'Usados antes:';

  @override
  String get cashWhatRequired => 'Escribe qué se compró';

  @override
  String get cashWhoRequired => 'Escribe a quién se le pagó';

  @override
  String get cashKeyBack => 'Borrar';

  @override
  String cashOutAmount(String amount) {
    return 'Sacar $amount';
  }

  @override
  String cashInAmount(String amount) {
    return 'Meter $amount';
  }

  @override
  String get cashPutIn => 'Meter efectivo';

  @override
  String get cashTakeOut => 'Sacar efectivo';

  @override
  String cashShiftOf(String name) {
    return 'Turno de $name';
  }

  @override
  String cashOpenFor(int hours, int minutes) {
    return 'Abierto hace $hours h $minutes min';
  }

  @override
  String get cashDayTitle => 'El día de la caja';

  @override
  String get cashStepOpen => 'Abrir con fondo';

  @override
  String cashStepOpenDetail(String time, String amount) {
    return '$time · contó $amount';
  }

  @override
  String get cashStepSell => 'Vender';

  @override
  String get cashStepSellNone => 'Todavía sin ventas';

  @override
  String cashStepSellDetail(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tickets',
      one: '1 ticket',
    );
    return '$_temp0 · última $time';
  }

  @override
  String get cashStepDrop => 'Retiro a caja fuerte';

  @override
  String get cashStepDropDone => 'Hecho en este turno';

  @override
  String cashStepDropLater(String amount) {
    return 'Cuando pase de $amount';
  }

  @override
  String cashStepDropNow(String amount) {
    return 'Sugerido: hay más de $amount';
  }

  @override
  String get cashStepDropTell => 'Avisa al encargado para hacer un retiro';

  @override
  String get cashStepClose => 'Contar y cerrar';

  @override
  String get cashStepCloseDetail => 'Conteo a ciegas y corte Z';

  @override
  String get cashStepBackup => 'Respaldo del día';

  @override
  String get cashStepBackupDetail => 'Guárdalo en Administrar al cerrar';

  @override
  String get cashPutInHint => 'Cambio, fondo extra';

  @override
  String get cashTakeOutHint => 'Compra, pago a alguien, retiro';

  @override
  String get cashOpenDrawerHint => 'Sin venta · queda registrado';

  @override
  String get cashCloseHint => 'Contar y sacar el corte Z';

  @override
  String get cashShouldHave => 'En el cajón debe haber';

  @override
  String get cashBlindTitle => 'Conteo a ciegas';

  @override
  String get cashBlindHint2 => 'Lo que debe haber se ve al cerrar el turno.';

  @override
  String cashDropSuggested(String amount) {
    return 'Retirar $amount sugerido';
  }

  @override
  String get cashSalesCash => 'Ventas efectivo';

  @override
  String get cashIns => 'Entradas';

  @override
  String get cashOuts => 'Salidas';

  @override
  String get cashMovementsTitle => 'Movimientos del turno';

  @override
  String get cashColTime => 'Hora';

  @override
  String get cashColKind => 'Tipo';

  @override
  String get cashColWhat => 'Para qué · a quién';

  @override
  String get cashColWho => 'Quién';

  @override
  String get cashColAmount => 'Monto';

  @override
  String get cashNoMovements => 'Todavía no hay entradas ni salidas.';

  @override
  String get cashKindIn => 'Entrada';

  @override
  String get cashKindOut => 'Salida';

  @override
  String get cashKindDrawer => 'Cajón';

  @override
  String get cashDrawerNoSale => 'Abierto sin venta';

  @override
  String cashApprovedBy(String name) {
    return 'aprobó $name';
  }

  @override
  String get cashCorteX => 'CORTE X';

  @override
  String get cashCorteXLive => 'Corte X en vivo';

  @override
  String get cashPrint => 'Imprimir';

  @override
  String get cashXCash => 'Efectivo';

  @override
  String get cashXPrepaid => 'Saldo cliente';

  @override
  String get cashXDeposits => 'Anticipos';

  @override
  String get cashXTotal => 'VENTA TOTAL';

  @override
  String get cashPastHint => 'Toca para ver o reimprimir';

  @override
  String get cashNoPastShifts => 'Todavía no hay cortes en esta caja.';

  @override
  String get cashBalanced => 'Cuadró';

  @override
  String cashShort(String amount) {
    return 'Faltó $amount';
  }

  @override
  String cashOver(String amount) {
    return 'Sobró $amount';
  }

  @override
  String cashPastWhen(String when, String name) {
    return '$when · $name';
  }

  @override
  String get rpTabPulse => '¿Cómo vamos?';

  @override
  String get rpTabProduction => 'Producción vs venta';

  @override
  String get rpWeekdays =>
      'lunes,martes,miércoles,jueves,viernes,sábado,domingo';

  @override
  String get rpWeekdaysShort => 'Lun,Mar,Mié,Jue,Vie,Sáb,Dom';

  @override
  String get rpMonthsShort => 'ene,feb,mar,abr,may,jun,jul,ago,sep,oct,nov,dic';

  @override
  String rpShortDate(int day, String month) {
    return '$day $month';
  }

  @override
  String get rpNoCompare => 'sin dato para comparar';

  @override
  String get rpSame => '■ igual';

  @override
  String rpPoints(String change) {
    return '$change pts';
  }

  @override
  String rpVsLast(String weekday) {
    return 'vs $weekday pasado';
  }

  @override
  String get rpVsNormal => 'vs promedio';

  @override
  String rpPulseDay(String weekday, String date) {
    return '$weekday $date · contra el $weekday pasado y el promedio de los últimos 4';
  }

  @override
  String rpPulseUntil(String weekday, String date, String time) {
    return '$weekday $date, hasta las $time · contra el $weekday pasado y el promedio de los últimos 4, a la misma hora';
  }

  @override
  String rpProjected(String amount) {
    return 'Va a cerrar en ~$amount si sigue igual';
  }

  @override
  String rpWasteNote(int units, String cost) {
    String _temp0 = intl.Intl.pluralLogic(
      units,
      locale: localeName,
      other: '$units piezas',
      one: '1 pieza',
    );
    return '$_temp0 · $cost a costo';
  }

  @override
  String get rpRunningTitle => 'Venta acumulada de hoy';

  @override
  String get rpToday => 'Hoy';

  @override
  String rpNormalDay(String weekday) {
    return '$weekday normal';
  }

  @override
  String rpPeakHour(int from, int to) {
    return 'Hora más fuerte: $from–$to h';
  }

  @override
  String get rpAlertsTitle => 'Para revisar hoy';

  @override
  String rpAlertsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count avisos',
      one: '1 aviso',
      zero: 'sin avisos',
    );
    return '$_temp0 · se calculan solos';
  }

  @override
  String get rpAlertsNone => 'Todo en orden: nada se salió de lo normal.';

  @override
  String rpAlertSoldOut(String name, String time) {
    return '$name se agotó a las $time';
  }

  @override
  String rpAlertSoldOutDetail(int pieces, String amount) {
    return 'Un día normal se venden ~$pieces más después de esa hora: unos $amount que no entraron.';
  }

  @override
  String get rpSeeProduct => 'Ver producto';

  @override
  String rpAlertShort(String name, int count) {
    return 'Los cortes de $name salieron cortos $count veces esta semana';
  }

  @override
  String rpAlertShortDetail(String amount) {
    return 'Faltaron $amount en total.';
  }

  @override
  String get rpSeeShifts => 'Ver cortes';

  @override
  String rpAlertDown(String name, int pct) {
    return '$name vendió $pct% menos que un día normal';
  }

  @override
  String rpAlertUp(String name, int pct) {
    return '$name vendió $pct% más que un día normal';
  }

  @override
  String rpAlertQty(int quantity, int normal) {
    return '$quantity piezas contra $normal de costumbre a esta hora.';
  }

  @override
  String rpAlertWaste(String pct) {
    return 'La merma subió a $pct';
  }

  @override
  String rpAlertWasteDetail(String pct) {
    return 'Un día normal es $pct.';
  }

  @override
  String rpAlertOrders(int count, int pieces) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pedidos',
      one: '1 pedido',
    );
    return 'Mañana hay $_temp0: $pieces piezas';
  }

  @override
  String rpAlertOrdersFirst(String time) {
    return 'El primero es a las $time.';
  }

  @override
  String get rpSeeOrders => 'Ver pedidos';

  @override
  String get rpHeatTitle => 'Cuándo se vende';

  @override
  String get rpLast4Weeks => 'últimas 4 semanas';

  @override
  String rpHeatPeak(String day, int from, int to) {
    return 'Hora pico: $day de $from a $to h.';
  }

  @override
  String get rpMoversTitle => 'Sube y baja hoy';

  @override
  String get rpMoversNone => 'Nada se mueve mucho de lo normal.';

  @override
  String rpMoverQty(int quantity, int normal) {
    return '$quantity · normal $normal';
  }

  @override
  String get rpCategory => 'Categoría';

  @override
  String get rpMake => 'Hacer';

  @override
  String get rpOrdersCol => 'De pedidos';

  @override
  String get rpLeft => 'Sobró';

  @override
  String get rpFilterAll => 'Todos';

  @override
  String rpFilterSoldOut(int count) {
    return 'Se agotaron · $count';
  }

  @override
  String rpFilterWaste(int count) {
    return 'Merma alta · $count';
  }

  @override
  String get rpProductionNone =>
      'No hay producción ni ventas registradas este día.';

  @override
  String get rpHowItWent => 'Cómo quedó';

  @override
  String get rpSoldOutCol => '¿Se agotó?';

  @override
  String get rpTomorrow => 'Mañana';

  @override
  String rpSoldOutAt(String time) {
    return 'Se agotó $time';
  }

  @override
  String rpForTomorrow(String weekday, String date) {
    return 'Para mañana · $weekday $date';
  }

  @override
  String rpForTomorrowHint(String weekday) {
    return 'Sugerencia con lo que se vendió en mostrador los últimos 4 $weekday, los pedidos ya apartados y si se agotó.';
  }

  @override
  String get rpTotalSuggested => 'Total sugerido';

  @override
  String rpVsToday(String change, int orders) {
    return '$change contra hoy · incluye $orders de pedidos';
  }

  @override
  String get rpRaise => 'Subir';

  @override
  String get rpLower => 'Bajar';

  @override
  String get rpOrdersTomorrow => 'Pedidos de mañana';

  @override
  String rpOrdersPieces(int tickets, int pieces) {
    return '$tickets · $pieces pz';
  }

  @override
  String get rpSuggestionNote =>
      'Es una sugerencia: el panadero la puede cambiar antes de hornear.';

  @override
  String get rpBakerList => 'Descargar lista para el panadero';

  @override
  String get rpProductionHint =>
      'Lo que se horneó, lo que se vendió y lo que sobró, producto por producto. Toca un producto para ver el detalle.';

  @override
  String get rpMadeNote => 'registrado en Producción';

  @override
  String rpSoldNote(int pct) {
    return '$pct% de lo horneado';
  }

  @override
  String get rpLeftNote => 'pasa a día anterior o merma';

  @override
  String rpPiecesPct(int count, String pct) {
    return '$count pz · $pct%';
  }

  @override
  String get rpLost => 'Venta perdida';

  @override
  String rpLostNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count productos se agotaron',
      one: '1 producto se agotó',
      zero: 'nada se agotó',
    );
    return '$_temp0';
  }

  @override
  String get rpClose => 'Cerrar';

  @override
  String rpItemSub(String category, String weekday, String date) {
    return '$category · $weekday $date';
  }

  @override
  String rpMissing(int count) {
    return 'faltaron ~$count pz';
  }

  @override
  String get rpHowItSold => 'Cómo se vendió';

  @override
  String rpItemChartHint(String weekday) {
    return 'Línea: hoy. Punteada gris: un $weekday normal. Línea negra: lo que se horneó.';
  }

  @override
  String rpPastDays(String weekday) {
    return '$weekday anteriores';
  }

  @override
  String get rpNo => 'no';

  @override
  String rpCalcTitle(String weekday) {
    return 'Mañana $weekday: cómo se calculó';
  }

  @override
  String rpCalcAverage(String weekday) {
    return 'Vendido en mostrador, prom. 4 $weekday';
  }

  @override
  String rpCalcSoldOut(int count) {
    return 'Se agotó $count de 4 veces';
  }

  @override
  String get rpCalcOrders => 'Pedidos de mañana';

  @override
  String get rpSuggested => 'Sugerido';

  @override
  String get ltPriceList => 'Cargar lista de precios';

  @override
  String ltPriceListBody(int count) {
    return 'Se cargarán $count productos de la lista de la panadería, cada uno por pieza con su precio. Los que ya existen solo cambian de precio.';
  }

  @override
  String get ltPriceListHide =>
      'Ocultar los productos que no están en la lista';

  @override
  String get ltPriceListHideHint =>
      'Se apagan, no se borran: puedes volver a encenderlos aquí.';

  @override
  String get ltPriceListLoad => 'Cargar';

  @override
  String ltPriceListDone(int created, int updated, int hidden) {
    return 'Listo: $created nuevos, $updated con precio nuevo, $hidden ocultos.';
  }

  @override
  String get ltPriceListError => 'No se pudo cargar la lista de precios.';

  @override
  String get rpBakerPrint => 'Imprimir lista para el panadero';

  @override
  String get rpBakerPrinted => 'Lista enviada a la impresora.';

  @override
  String get rpBakerNoPrinter =>
      'No se pudo imprimir. Revisa la impresora en Caja.';

  @override
  String get rpBakerTitle => 'Lista para el panadero';

  @override
  String get ltInsightsDate => 'Día';

  @override
  String get adminViewCards => 'Tarjetas';

  @override
  String get adminViewTable => 'Tabla';

  @override
  String get catalogColProduct => 'Producto';

  @override
  String get catalogColCategory => 'Categoría';

  @override
  String get catalogColVariants => 'Variantes';

  @override
  String get catalogColPrice => 'Precio';

  @override
  String staffOnTill(String name) {
    return 'En caja: $name';
  }

  @override
  String get adminEdit => 'Editar';

  @override
  String get backofficeRememberMe => 'Mantener sesión iniciada';

  @override
  String get backofficeRememberMeHint =>
      'Hasta 7 días en este equipo. No lo marques en una computadora compartida.';

  @override
  String get backofficeSignedOutIdle =>
      'Cerramos tu sesión tras 30 minutos sin actividad. Vuelve a entrar.';

  @override
  String get backofficeSessionExpired => 'Tu sesión terminó. Vuelve a entrar.';

  @override
  String get salesKpiNet => 'Venta neta';

  @override
  String get salesKpiTickets => 'Tickets';

  @override
  String get salesKpiAverage => 'Ticket promedio';

  @override
  String get salesKpiRefunds => 'Devoluciones';

  @override
  String salesKpiUp(String percent) {
    return '▲ $percent% vs anterior';
  }

  @override
  String salesKpiDown(String percent) {
    return '▼ $percent% vs anterior';
  }

  @override
  String get salesKpiSame => 'Igual que antes';

  @override
  String get salesKpiNoPrevious => 'Sin periodo previo';

  @override
  String get salesKpiPickDates =>
      'Elige fechas para ver las cifras del periodo.';

  @override
  String get salesLast7Days => 'Últimos 7 días';

  @override
  String get salesFilterAll => 'Todas';

  @override
  String get salesFilterCompleted => 'Completadas';

  @override
  String get salesFilterRefunded => 'Con devolución';

  @override
  String get salesFilterVoided => 'Canceladas';

  @override
  String get salesSearchHint => 'Buscar folio o producto';

  @override
  String get salesColBranch => 'Sucursal';

  @override
  String get salesColProducts => 'Productos';

  @override
  String get salesColPayment => 'Pago';

  @override
  String salesItemPreview(int quantity, String product) {
    return '$quantity $product';
  }

  @override
  String salesItemsMore(int count) {
    return '+$count más';
  }

  @override
  String get salesPayCash => 'Efectivo';

  @override
  String get salesPayPrepaid => 'Saldo de cliente';

  @override
  String salesPaymentPrepaid(String amount) {
    return 'Saldo del cliente $amount';
  }

  @override
  String salesShowing(int shown, int total) {
    return 'Mostrando $shown de $total';
  }

  @override
  String salesDetailWhen(String date, String branch, String device) {
    return '$date · $branch · $device';
  }

  @override
  String salesDetailCashier(String name) {
    return 'Atendió $name';
  }

  @override
  String get salesCopyFolio => 'Copiar folio';

  @override
  String get salesFolioCopied => 'Folio copiado';

  @override
  String get salesTillActionsHint =>
      'Las devoluciones y la reimpresión del ticket se hacen en la caja de la sucursal con este folio.';

  @override
  String get salesExportExcel => 'Exportar Excel';

  @override
  String get receiptColQty => 'CANT';

  @override
  String get receiptColProduct => 'PRODUCTO';

  @override
  String get receiptColUnit => 'P/U';

  @override
  String get receiptColAmount => 'IMPORTE';

  @override
  String receiptDayOldWas(String full) {
    return 'Día anterior, antes $full';
  }

  @override
  String receiptEach(String price) {
    return '$price c/u';
  }

  @override
  String get receiptQrHint => 'Escanee el código';

  @override
  String receiptSaved(String amount) {
    return 'Hoy ahorró $amount';
  }

  @override
  String get receiptFolioLabel => 'Folio';

  @override
  String get receiptDateLabel => 'Fecha';

  @override
  String get receiptServedLabel => 'Atendió';

  @override
  String receiptPieces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count piezas',
      one: '1 pieza',
    );
    return '$_temp0';
  }

  @override
  String get receiptThanksArtisan => 'Gracias por preferirnos';

  @override
  String get navTicket => 'Ticket';

  @override
  String get tkTitle => 'Diseño del ticket';

  @override
  String get tkHint =>
      'Elija cómo se ve el ticket que imprimen las cajas. Los cambios llegan a las tabletas al sincronizar.';

  @override
  String get tkHintLight =>
      'Elija cómo se ve el ticket que imprime esta tableta.';

  @override
  String get tkBusiness => 'Datos del negocio';

  @override
  String get tkDesign => 'Diseño';

  @override
  String get tkDesignClassic => 'Clásica';

  @override
  String get tkDesignClassicHint => 'Centrada, con el total en franja negra';

  @override
  String get tkDesignClassicSaver => 'Clásica, ahorro de tinta';

  @override
  String get tkDesignClassicSaverHint =>
      'El total entre líneas dobles, sin fondo negro';

  @override
  String get tkDesignModern => 'Moderna';

  @override
  String get tkDesignModernHint => 'Logotipo a la izquierda y código QR';

  @override
  String get tkDesignArtisan => 'Artesanal';

  @override
  String get tkDesignArtisanHint => 'Adornos y lo que ahorró el cliente';

  @override
  String get tkLogo => 'Logotipo';

  @override
  String get tkLogoHint =>
      'PNG o JPG, de preferencia con fondo blanco. Se convierte a blanco y negro para la impresora.';

  @override
  String get tkLogoUpload => 'Subir logotipo';

  @override
  String get tkLogoRemove => 'Quitar';

  @override
  String get tkLogoSize => 'Tamaño';

  @override
  String get tkLogoSmall => 'Chico';

  @override
  String get tkLogoMedium => 'Mediano';

  @override
  String get tkLogoLarge => 'Grande';

  @override
  String get tkLogoError =>
      'No se pudo leer la imagen. Pruebe con un PNG o JPG.';

  @override
  String get tkQr => 'Código QR (opcional)';

  @override
  String get tkQrHint =>
      'A dónde lleva: página de facturación, WhatsApp o Instagram. Si se deja vacío, no se imprime.';

  @override
  String get tkPreview => 'Vista previa';

  @override
  String get tkSaved => 'Diseño del ticket guardado';

  @override
  String get tkLoadError => 'No se pudo cargar el diseño del ticket.';

  @override
  String get oaKpiCustomers => 'Clientes';

  @override
  String oaKpiCustomersSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count con pedido fijo',
      one: '1 con pedido fijo',
      zero: 'Ninguno con pedido fijo',
    );
    return '$_temp0';
  }

  @override
  String get oaKpiOwed => 'Por cobrar';

  @override
  String oaKpiOwedSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clientes con adeudo',
      one: '1 cliente con adeudo',
      zero: 'Nadie debe',
    );
    return '$_temp0';
  }

  @override
  String get oaKpiToday => 'Pedidos de hoy';

  @override
  String oaKpiTodaySub(int done, int pending) {
    return '$done entregados · $pending pendientes';
  }

  @override
  String get oaKpiWeekly => 'Pedidos fijos por semana';

  @override
  String get oaKpiWeeklySub => 'Lo que suman los pedidos fijos activos';

  @override
  String get oaFilterAll => 'Todos';

  @override
  String get oaFilterOwing => 'Con adeudo';

  @override
  String get oaFilterStanding => 'Pedido fijo';

  @override
  String get oaFilterToday => 'Hoy';

  @override
  String get oaFilterPaused => 'Pausados';

  @override
  String get oaViewTable => 'Tabla';

  @override
  String get oaViewCards => 'Tarjetas';

  @override
  String get oaColCustomer => 'Cliente';

  @override
  String get oaColStanding => 'Pedido fijo';

  @override
  String get oaColNext => 'Próxima entrega';

  @override
  String get oaColState => 'Estado';

  @override
  String get oaColBalance => 'Saldo';

  @override
  String get oaNoStanding => 'Sin pedido fijo';

  @override
  String get oaStateActive => 'Activo';

  @override
  String get oaStatePaused => 'Pausado';

  @override
  String oaStatePausedUntil(String date) {
    return 'Pausado hasta $date';
  }

  @override
  String get oaStateNone => 'Sin pedidos';

  @override
  String oaOwes(String amount) {
    return 'Debe $amount';
  }

  @override
  String get oaUpToDate => 'Al corriente';

  @override
  String oaInFavor(String amount) {
    return 'A favor $amount';
  }

  @override
  String oaNextToday(String time) {
    return 'Hoy $time';
  }

  @override
  String oaNextTomorrow(String time) {
    return 'Mañana $time';
  }

  @override
  String oaNextOn(String date, String time) {
    return '$date $time';
  }

  @override
  String get oaWeekdaysShort => 'lun,mar,mié,jue,vie,sáb,dom';

  @override
  String get oaMonthsShort => 'ene,feb,mar,abr,may,jun,jul,ago,sep,oct,nov,dic';

  @override
  String get oaExport => 'Exportar';

  @override
  String oaExported(String name) {
    return 'Lista descargada: $name';
  }

  @override
  String get oaCsvHeader =>
      'Cliente,Teléfono,Pedido fijo,Próxima entrega,Estado,Saldo';

  @override
  String get oaPay => 'Registrar pago';

  @override
  String oaPayTitle(String name) {
    return 'Pago de $name';
  }

  @override
  String get oaPayHint =>
      'Para pagos recibidos fuera de la caja: transferencia, tarjeta o efectivo entregado en oficina. No se suma al efectivo de ningún turno.';

  @override
  String get oaPayAmount => 'Importe';

  @override
  String get oaPayMethod => 'Forma de pago';

  @override
  String get oaMethodCash => 'Efectivo';

  @override
  String get oaMethodTransfer => 'Transferencia';

  @override
  String get oaMethodCard => 'Tarjeta';

  @override
  String get oaPayNote => 'Nota (opcional)';

  @override
  String get oaPayNoteHint => 'Ej. referencia de la transferencia';

  @override
  String get oaPayDone => 'Pago registrado';

  @override
  String get oaPayInvalid => 'Escriba un importe mayor a cero.';

  @override
  String oaPayAll(String amount) {
    return 'Todo lo que debe ($amount)';
  }

  @override
  String get oaBalanceOwes => 'DEBE';

  @override
  String get oaBalanceFavor => 'SALDO A FAVOR';

  @override
  String get oaBalanceZero => 'AL CORRIENTE';

  @override
  String get oaOrdersTitle => 'PEDIDOS';

  @override
  String get oaMovementsTitle => 'ÚLTIMOS MOVIMIENTOS';

  @override
  String get oaNoOrders => 'Sin pedidos todavía.';

  @override
  String get oaNoMovements => 'Sin movimientos todavía.';

  @override
  String get oaPickCustomer =>
      'Elija un cliente para ver sus pedidos, saldo y movimientos.';

  @override
  String get oaNoMatches => 'Ningún cliente con este filtro.';

  @override
  String oaEntryMethod(String kind, String method) {
    return '$kind · $method';
  }

  @override
  String get oaEntryPayment => 'Pago';

  @override
  String oaFilterCount(String label, int count) {
    return '$label  $count';
  }

  @override
  String get kioskTitle => 'Modo kiosko';

  @override
  String get kioskTooltip => 'Modo kiosko (bloquear la tableta)';

  @override
  String get kioskIntro =>
      'Deja la tableta solo con esta app: sin Inicio, sin notificaciones y sin poder desinstalarla. Se abre sola al encender.';

  @override
  String get kioskNotOwner =>
      'Esta tableta aún no está preparada para el modo kiosko completo: hay que restablecerla y conectarla una vez a la Mac. Mientras, puedes fijar la pantalla (se quita con el PIN de la tableta).';

  @override
  String get kioskStateOn => 'Activo: la tableta solo abre esta app.';

  @override
  String get kioskStateOff => 'Desactivado.';

  @override
  String get kioskStatePinned => 'Pantalla fijada en esta app.';

  @override
  String get kioskEnable => 'Activar modo kiosko';

  @override
  String get kioskPin => 'Fijar pantalla';

  @override
  String get kioskDisable => 'Desactivar';

  @override
  String get kioskMaintenance => 'Mantenimiento';

  @override
  String get kioskMaintenanceHint =>
      'Libera la tableta y abre Ajustes de Android (por ejemplo, para cambiar el Wi-Fi). Al volver a la app se bloquea de nuevo.';

  @override
  String get kioskRelease => 'Quitar el control de la tableta';

  @override
  String get kioskReleaseConfirm =>
      'Se apaga el modo kiosko y la tableta queda libre: se puede desinstalar apps, entrar a Ajustes y agregar cuentas. Puedes volver a activarlo cuando quieras desde aquí. ¿Continuar?';

  @override
  String get kioskReleaseForever => 'Liberar para siempre';

  @override
  String get kioskReleaseForeverConfirm =>
      'La app dejará de administrar la tableta por completo. Ya no podrá volver a activar el modo kiosko desde aquí: habrá que conectarla por USB a la computadora (o restablecerla). Úsalo solo para retirar la tableta. ¿Continuar?';

  @override
  String kioskError(String message) {
    return 'No se pudo: $message';
  }

  @override
  String get tkScopeCompany => 'Empresa';

  @override
  String get tkScopeHint =>
      'Empresa: lo que comparten todas las sucursales. Cada sucursal pone su dirección y teléfono, y si lo necesita, su propio nombre, pie, diseño, logo y QR.';

  @override
  String get tkCompanyAddressNote =>
      'La dirección y el teléfono que imprime el ticket se capturan en cada sucursal.';

  @override
  String get tkBranchData => 'Datos de la sucursal';

  @override
  String get tkBranchAddressMissing =>
      'Falta la dirección: el ticket de esta sucursal no imprime ninguna hasta que la captures.';

  @override
  String get tkSameAsCompany => 'Igual que la empresa';

  @override
  String get tkOwn => 'Propio';

  @override
  String get tkStyle => 'Diseño, logo y QR';

  @override
  String tkCompanyValue(String value) {
    return 'De la empresa: $value';
  }

  @override
  String tkBranchSaved(String branch) {
    return 'Ticket de $branch guardado';
  }

  @override
  String get rpTabCollections => 'Cobranza';

  @override
  String rrVsPrevious(String change) {
    return '$change vs periodo anterior';
  }

  @override
  String get rrTrend => 'Venta por día';

  @override
  String get rrTrendLegend => 'Color: este periodo · gris: periodo anterior';

  @override
  String get rrBottom => 'Menos vendidos';

  @override
  String get rrNoSales => 'Sin ventas en este periodo';

  @override
  String get rrShare => '% del total';

  @override
  String get rrSearchProduct => 'Buscar producto';

  @override
  String get rrNetAfterRefunds => 'Neto';

  @override
  String get rrOwed => 'Por cobrar';

  @override
  String get rrOwing => 'Clientes que deben';

  @override
  String get rrCredit => 'Saldo a favor';

  @override
  String get rrCollected => 'Cobrado en el periodo';

  @override
  String get rrMethodCash => 'Efectivo';

  @override
  String get rrMethodTransfer => 'Transferencia';

  @override
  String get rrMethodCard => 'Tarjeta';

  @override
  String get rrMethodTill => 'En caja';

  @override
  String get rrAging => 'Antigüedad de la deuda';

  @override
  String get rrAging07 => '0 a 7 días';

  @override
  String get rrAging830 => '8 a 30 días';

  @override
  String get rrAging3160 => '31 a 60 días';

  @override
  String get rrAging61 => 'Más de 60 días';

  @override
  String get rrDebtors => 'Quién debe';

  @override
  String get rrCustomer => 'Cliente';

  @override
  String get rrBalance => 'Saldo';

  @override
  String get rrDebtSince => 'Debe desde';

  @override
  String rrDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
      zero: 'hoy',
    );
    return '$_temp0';
  }

  @override
  String get rrLastPayment => 'Último pago';

  @override
  String get rrNever => 'Nunca';

  @override
  String get rrSeeOrders => 'Ver en Pedidos';

  @override
  String get rrNobodyOwes => 'Nadie debe: todo al corriente.';

  @override
  String rrCustomersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clientes',
      one: '1 cliente',
    );
    return '$_temp0';
  }

  @override
  String get rrStockExport => 'Exportar inventario del periodo';

  @override
  String rrTrendTip(String day, String now, String before) {
    return '$day: $now · antes $before';
  }

  @override
  String rrPercent(String value) {
    return '$value%';
  }

  @override
  String rrAgingLabel(String bucket, String customers) {
    return '$bucket · $customers';
  }

  @override
  String get auIntro =>
      'Quién hizo qué, cuándo y en qué sucursal. Lo sensible aparece marcado.';

  @override
  String get auSensitiveWeek => 'Sensibles en el periodo';

  @override
  String auSensitiveSub(int refunds, int variances, int pins) {
    return '$refunds devoluciones · $variances diferencias de caja · $pins PIN fallidos';
  }

  @override
  String get auDiscounts => 'Descuentos fuera de límite';

  @override
  String get auDiscountsSub => 'Con autorización de un gerente';

  @override
  String get auRefunds => 'Devoluciones y cancelaciones';

  @override
  String get auRefundsSub => 'Tickets devueltos o descartados';

  @override
  String get auTotal => 'Eventos en el periodo';

  @override
  String auRoutineHidden(int count) {
    return '$count de rutina ocultos';
  }

  @override
  String get auCategory => 'Categoría';

  @override
  String get auCatAll => 'Todo';

  @override
  String get auCatSales => 'Ventas y pedidos';

  @override
  String get auCatCash => 'Caja y cortes';

  @override
  String get auCatAccess => 'Accesos y dispositivos';

  @override
  String get auCatStaff => 'Personal';

  @override
  String get auCatStock => 'Inventario';

  @override
  String get auCatSettings => 'Configuración';

  @override
  String get auOnlySensitive => 'Solo sensibles';

  @override
  String get auHideRoutine => 'Ocultar rutina';

  @override
  String get auRoutineHelp =>
      'Rutina: producción capturada, merma registrada, entradas y salidas del sistema.';

  @override
  String get auSensitive => 'Sensible';

  @override
  String get auReview => 'Revisar';

  @override
  String get auToday => 'Hoy';

  @override
  String get auYesterday => 'Ayer';

  @override
  String get auExport => 'Exportar CSV';

  @override
  String auExported(String name) {
    return 'Se descargó $name';
  }

  @override
  String get auWhen => 'Fecha';

  @override
  String get auWho => 'Quién';

  @override
  String get auWhat => 'Qué';

  @override
  String get auWhere => 'Sucursal';

  @override
  String get auDetails => 'Detalle';

  @override
  String auActionName(String action) {
    String _temp0 = intl.Intl.selectLogic(action, {
      'branch_ticket_changed': 'Cambió el ticket de una sucursal',
      'catalog_category_created': 'Categoría creada',
      'catalog_cost_changed': 'Costo cambiado',
      'catalog_product_updated': 'Producto modificado',
      'customer_created': 'Cliente registrado',
      'customer_updated': 'Cliente modificado',
      'order_created': 'Pedido creado',
      'order_updated': 'Pedido modificado',
      'order_missed': 'Pedido no recogido',
      'order_picked_up': 'Pedido entregado',
      'order_prepaid': 'Anticipo de pedido',
      'oven_branch_changed': 'Horno activado o desactivado',
      'oven_fee_changed': 'Tarifa de horneado cambiada',
      'oven_picked_up': 'Horneado entregado',
      'oven_received': 'Horneado recibido',
      'settings_receipt_changed': 'Cambió el ticket',
      'stock_count_adjusted': 'Conteo de inventario ajustado',
      'stock_production_entered': 'Producción capturada',
      'stock_waste_recorded': 'Merma registrada',
      'stock_packed': 'Bolsas de pan frío armadas',
      'stock_ledger_mismatch': 'Diferencia en inventario',
      'stock_transfer_mismatch': 'Traspaso con diferencia',
      'stock_transfer_received': 'Traspaso recibido',
      'stock_transfer_sent': 'Traspaso enviado',
      'sync_quarantine_resolved': 'Registro de sincronización resuelto',
      'customer_payment': 'Pago de cliente registrado',
      'other': '-',
    });
    return '$_temp0';
  }

  @override
  String auField(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'reason': 'Motivo',
      'quantity': 'Cantidad',
      'folio': 'Ticket',
      'totalCents': 'Total',
      'amountCents': 'Monto',
      'floatCents': 'Fondo',
      'countedCents': 'Contado',
      'expectedCents': 'Esperado',
      'varianceCents': 'Diferencia',
      'method': 'Método',
      'kind': 'Tipo',
      'note': 'Nota',
      'name': 'Nombre',
      'code': 'Clave',
      'role': 'Puesto',
      'attempts': 'Intentos',
      'tag': 'Etiqueta',
      'feeCents': 'Cobro',
      'charged': 'Se cobró',
      'producedOn': 'Horneado el',
      'counted': 'Contado',
      'expected': 'Esperado',
      'difference': 'Diferencia',
      'fields': 'Campos',
      'appVersion': 'Versión',
      'displayName': 'Nombre',
      'fullName': 'Nombre completo',
      'lines': 'Productos',
      'zNumber': 'Corte Z',
      'permission': 'Permiso',
      'paid': 'Pagado',
      'offline': 'Sin conexión',
      'enabled': 'Activo',
      'baseCents': 'Precio base',
      'perKgCents': 'Precio por kg',
      'chargedToStaff': 'Se cobró al empleado',
      'design': 'Diseño',
      'footer': 'Pie',
      'address': 'Dirección',
      'phone': 'Teléfono',
      'rfc': 'RFC',
      'effectiveFrom': 'Desde',
      'ticket': 'Ticket',
      'other': '-',
    });
    return '$_temp0';
  }

  @override
  String auValue(String value) {
    String _temp0 = intl.Intl.selectLogic(value, {
      'UNSOLD': 'No se vendió',
      'QUALITY': 'Calidad',
      'OTHER': 'Otro',
      'DAMAGED': 'Dañado',
      'EXPIRED': 'Caducado',
      'invalid_pin': 'PIN incorrecto',
      'invalid_password': 'Contraseña incorrecta',
      'WRONG_CHANGE': 'Cambio mal dado',
      'IN': 'Entrada',
      'OUT': 'Salida',
      'pin': 'PIN',
      'password': 'Contraseña',
      'ONE_OFF': 'Una vez',
      'RECURRING': 'Recurrente',
      'TILL': 'Caja',
      'CASH': 'Efectivo',
      'TRANSFER': 'Transferencia',
      'CARD': 'Tarjeta',
      'true': 'Sí',
      'false': 'No',
      'other': '-',
    });
    return '$_temp0';
  }

  @override
  String get doWithRule => 'Productos con regla';

  @override
  String doOf(int total) {
    return 'de $total';
  }

  @override
  String get doDiscountedToday => 'Rebajados hoy en vitrina';

  @override
  String get doWasteTomorrow => 'Pasan a merma mañana';

  @override
  String doWasteCost(String amount) {
    return 'Costo estimado $amount';
  }

  @override
  String get doRecovered => 'Recuperado con rebaja (30 días)';

  @override
  String doRecoveredSub(int units) {
    return '$units piezas que iban a merma';
  }

  @override
  String get doSearch => 'Buscar producto…';

  @override
  String doFilterAll(int count) {
    return 'Todos $count';
  }

  @override
  String doFilterWith(int count) {
    return 'Con regla $count';
  }

  @override
  String doFilterWithout(int count) {
    return 'Sin regla $count';
  }

  @override
  String get doAllCategories => 'Todas las categorías';

  @override
  String get doProduct => 'Producto';

  @override
  String get doPrice => 'Precio';

  @override
  String get doTimeline => 'Día 0 → 1 → 2 → 3';

  @override
  String get doReduced => 'Rebajado';

  @override
  String get doNormal => 'Normal';

  @override
  String get doWaste => 'Merma';

  @override
  String get doAlwaysNormal => 'Siempre a precio normal';

  @override
  String get doNoRule => 'Sin regla';

  @override
  String doDiscountShort(String percent) {
    return '−$percent%';
  }

  @override
  String doDayN(int n) {
    return 'Día $n';
  }

  @override
  String get doTodayCol => 'Hoy';

  @override
  String doEditor(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count productos',
      one: '1 producto',
    );
    return 'Regla para $_temp0';
  }

  @override
  String get doEditorHint =>
      'Elige productos en la lista para ponerles una regla.';

  @override
  String get doTemplates => 'Plantillas';

  @override
  String get doTemplateSweet => 'Pan dulce · −30% día 1 · merma día 3';

  @override
  String get doTemplateBolillo => 'Bolillo · −50% día 1 · merma día 2';

  @override
  String get doTemplateWasteOnly => 'Solo merma día 2';

  @override
  String get doFrom => 'Rebaja desde el día';

  @override
  String get doDiscount => 'Descuento %';

  @override
  String get doWasteOn => 'Merma el día';

  @override
  String get doPreview => 'Así se verá en la caja';

  @override
  String doPreviewOf(String name) {
    return 'Precios de $name.';
  }

  @override
  String doApplyTo(int count) {
    return 'Aplicar a $count';
  }

  @override
  String get doClear => 'Quitar regla';

  @override
  String doSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count productos seleccionados',
      one: '1 producto seleccionado',
    );
    return '$_temp0';
  }

  @override
  String get doClearSelection => 'Limpiar selección';

  @override
  String get syIntro =>
      'Si cada caja está subiendo sus ventas al servidor, y qué hacer cuando algo no entra.';

  @override
  String get syAllGood => 'Todo está al día';

  @override
  String get syAllGoodSub =>
      'Todas las cajas activas hablaron con el servidor en los últimos 10 minutos.';

  @override
  String syLateTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cajas no se han conectado',
      one: 'Una caja no se ha conectado',
    );
    return '$_temp0';
  }

  @override
  String get syLateSub =>
      'Lo que vendan se guarda en la tableta y se sube solo cuando vuelva el internet; nada se pierde.';

  @override
  String syReviewTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hay $count registros por revisar',
      one: 'Hay 1 registro por revisar',
    );
    return '$_temp0';
  }

  @override
  String get syReviewSub =>
      'El servidor no pudo guardar algo que mandó una caja. Revísalo abajo.';

  @override
  String get syTillsUp => 'cajas al día';

  @override
  String get syPendingLabel => 'por subir';

  @override
  String get syToReview => 'por revisar';

  @override
  String get syTills => 'Cajas';

  @override
  String get syOnline => 'En línea';

  @override
  String get syLate => 'Atrasada';

  @override
  String get syOffline => 'Sin conexión';

  @override
  String get syNever => 'Nunca se conectó';

  @override
  String get syLastSeen => 'Último contacto';

  @override
  String get syLastPush => 'Última subida';

  @override
  String get syPending => 'Pendientes';

  @override
  String get syPendingUnknown => 'sin dato';

  @override
  String get syNothing => 'nunca';

  @override
  String get syOfflineHelp =>
      'Revisa el internet de la sucursal. Lo vendido sigue guardado en la tableta.';

  @override
  String get syLateHelp =>
      'Puede ser una pausa normal; si sigue así, revisa la tableta.';

  @override
  String get syInbox => 'Por revisar';

  @override
  String syInboxOpen(int count) {
    return 'Pendientes $count';
  }

  @override
  String syInboxResolved(int count) {
    return 'Resueltos $count';
  }

  @override
  String get syRetry => 'Reintentar';

  @override
  String get syTechnical => 'Ver datos técnicos';

  @override
  String get syHideTechnical => 'Ocultar datos técnicos';

  @override
  String get sySuggestion => 'Sugerencia:';

  @override
  String get syLast24 => 'Últimas 24 horas';

  @override
  String get syByHour => 'Registros recibidos por hora';

  @override
  String syTypeName(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'sale_completed': 'Venta',
      'sale_refunded': 'Devolución',
      'oven_received': 'Horneado recibido',
      'oven_status': 'Estado de horneado',
      'oven_picked_up': 'Horneado entregado',
      'order_prepaid': 'Anticipo de pedido',
      'stock_produced': 'Producción',
      'stock_wasted': 'Merma',
      'stock_production_undone': 'Producción deshecha',
      'stock_counted': 'Conteo',
      'stock_packed': 'Bolsas de pan frío',
      'shift_opened': 'Apertura de turno',
      'cash_movement': 'Movimiento de caja',
      'shift_closed': 'Corte',
      'audit_offline_event': 'Evento sin conexión',
      'other': '-',
    });
    return '$_temp0';
  }

  @override
  String syErrorTitle(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'NOT_FOUND': 'Se refiere a algo que ya no existe',
      'VALIDATION_FAILED': 'Datos incompletos o inválidos',
      'CONFLICT': 'Choca con otro registro',
      'PERMISSION_DENIED': 'La persona no tenía permiso',
      'SYNC_UNKNOWN_TYPE': 'La caja tiene una versión distinta',
      'SYNC_INVALID_PAYLOAD': 'Datos dañados',
      'other': 'No se pudo guardar',
    });
    return '$_temp0';
  }

  @override
  String syErrorHint(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'NOT_FOUND': 'Si el producto, cliente o turno se borró a propósito, márcalo como resuelto con una nota.',
      'VALIDATION_FAILED':
          'Anota qué pasó y márcalo como resuelto; si se repite, avísanos.',
      'CONFLICT': 'Revisa que no esté duplicado y márcalo como resuelto.',
      'PERMISSION_DENIED':
          'Revisa los permisos de esa persona y márcalo como resuelto.',
      'SYNC_UNKNOWN_TYPE':
          'Actualiza la app de esa caja y márcalo como resuelto.',
      'SYNC_INVALID_PAYLOAD':
          'Anota qué pasó y márcalo como resuelto; si se repite, avísanos.',
      'other': 'Anota qué pasó y márcalo como resuelto.',
    });
    return '$_temp0';
  }

  @override
  String syRecordOf(String type, String device, String when) {
    return '$type de $device · $when';
  }

  @override
  String auPair(String a, String b) {
    return '$a · $b';
  }

  @override
  String auLabel(String label) {
    return '$label: ';
  }

  @override
  String get syNow => 'hace un momento';

  @override
  String syMinutesAgo(int n) {
    return 'hace $n min';
  }

  @override
  String syHoursAgo(int n) {
    return 'hace $n h';
  }

  @override
  String syOfTotal(int a, int b) {
    return '$a/$b';
  }

  @override
  String auRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String ivChangeVs(Object change) {
    return '$change vs. periodo anterior';
  }

  @override
  String get ivHowCountsTitle => '¿Cómo se cuenta?';

  @override
  String get ivHowCountsBody =>
      'Los conteos se hacen en la tableta: Producción → Inventario → Contar inventario. Pueden contar el dueño y los gerentes de sucursal. Aquí ves cada producto contado: lo que el sistema esperaba, lo que se contó y quién lo contó.';

  @override
  String get ivWasteCost => 'Costo de la merma';

  @override
  String get ivWasteUnits => 'Piezas tiradas';

  @override
  String get ivWasteShare => '% de lo horneado';

  @override
  String ivWasteShareNote(Object count) {
    return 'de $count pzas horneadas · meta: menos de 5%';
  }

  @override
  String get ivWasteNoProduction => 'Sin producción registrada en el periodo';

  @override
  String get ivUncosted => 'Merma sin costo';

  @override
  String ivUncostedNote(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count productos sin costo',
      one: '1 producto sin costo',
      zero: 'Todo lo tirado tiene costo',
    );
    return '$_temp0';
  }

  @override
  String get ivByDay => 'Merma por día';

  @override
  String get ivByDayHint => 'En pesos, por motivo';

  @override
  String get ivByDayHintUnits => 'En piezas, por motivo';

  @override
  String get ivByReason => 'Por motivo';

  @override
  String get ivTopWaste => 'Productos que más se tiran';

  @override
  String get ivSortCost => 'Por costo';

  @override
  String get ivSortShare => 'Por % de lo horneado';

  @override
  String get ivColProduct => 'Producto';

  @override
  String get ivColPieces => 'Piezas';

  @override
  String get ivColCost => 'Costo';

  @override
  String get ivColShare => '% de lo horneado';

  @override
  String get ivRecords => 'Registros';

  @override
  String get ivAllReasons => 'Todos';

  @override
  String ivRecordLine(Object branch, Object reason, Object staff) {
    return '$reason · $staff · $branch';
  }

  @override
  String ivShowMore(Object count) {
    return 'Ver $count más';
  }

  @override
  String get ivNoWaste => 'No se registró merma en este periodo.';

  @override
  String get ivToday => 'Hoy';

  @override
  String get ivYesterday => 'Ayer';

  @override
  String ivWasteTopInsight(Object amount, Object product) {
    return '$product es lo que más cuesta en merma: $amount en el periodo. Considera hornear menos o ponerle regla de pan del día anterior.';
  }

  @override
  String get ivDayOldLink => 'Reglas del día anterior';

  @override
  String get ivAccuracy => 'Precisión del inventario';

  @override
  String ivAccuracyNote(Object exact, Object lines) {
    return '$exact de $lines productos contados cuadraron';
  }

  @override
  String get ivNetDiff => 'Diferencia neta';

  @override
  String ivNetDiffNote(Object over, Object short) {
    return 'Faltaron $short · sobraron $over pzas';
  }

  @override
  String get ivNetCost => 'Impacto en pesos';

  @override
  String get ivNetCostNote => 'a costo de producción';

  @override
  String get ivUncounted => 'Sin contar en 30 días';

  @override
  String get ivUncountedNote => 'con existencia y sin contar';

  @override
  String ivProductsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count productos',
      one: '1 producto',
    );
    return '$_temp0';
  }

  @override
  String get ivCountsTitle => 'Productos contados';

  @override
  String ivFilterAll(Object count) {
    return 'Todos $count';
  }

  @override
  String ivFilterShort(Object count) {
    return 'Faltantes $count';
  }

  @override
  String ivFilterOver(Object count) {
    return 'Sobrantes $count';
  }

  @override
  String ivFilterExact(Object count) {
    return 'Exactos $count';
  }

  @override
  String get ivColWhen => 'Cuándo';

  @override
  String get ivColExpected => 'Esperado';

  @override
  String get ivColCounted => 'Contado';

  @override
  String get ivColDiff => 'Diferencia';

  @override
  String get ivColPesos => 'Pesos';

  @override
  String get ivColWho => 'Quién';

  @override
  String get ivExact => 'Exacto';

  @override
  String get ivCountsLegend =>
      'Rojo: faltó (se vendió sin cobrar, se tiró sin registrar o se perdió). Azul: sobró (producción sin registrar).';

  @override
  String get ivRepeat => 'Fallan seguido';

  @override
  String get ivRepeatHint => 'Productos con diferencia en 2 o más conteos';

  @override
  String get ivRepeatNone => 'Ningún producto falla seguido.';

  @override
  String ivRepeatLine(Object counts, Object misses) {
    return '$misses de $counts conteos';
  }

  @override
  String get ivUncountedNone => 'Todo lo que tiene existencia se contó.';

  @override
  String get ivUncountedHint => 'Tienen existencia y nadie los ha contado.';

  @override
  String get ivNoCounts => 'No hubo conteos en este periodo.';

  @override
  String get ivCostsCaptured => 'Costos capturados';

  @override
  String ivCostsCapturedValue(Object done, Object total) {
    return '$done de $total';
  }

  @override
  String get ivCostsCapturedNote =>
      'Los que faltan salen primero, ordenados por lo que más se vende.';

  @override
  String get ivAvgMargin => 'Margen promedio';

  @override
  String get ivAvgMarginNote => 'de lo que tiene costo';

  @override
  String get ivLowMargin => 'Margen bajo';

  @override
  String get ivLowMarginNote => 'menos de 30%: revisa precio o receta';

  @override
  String ivFilterMissing(Object count) {
    return 'Sin costo $count';
  }

  @override
  String ivFilterLow(Object count) {
    return 'Margen bajo $count';
  }

  @override
  String get ivSearch => 'Buscar producto';

  @override
  String get ivAllCategories => 'Todas las categorías';

  @override
  String ivSelected(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seleccionadas',
      one: '1 seleccionada',
    );
    return '$_temp0';
  }

  @override
  String get ivCostForAll => 'Costo para todas';

  @override
  String get ivApply => 'Aplicar';

  @override
  String get ivClearSelection => 'Quitar selección';

  @override
  String get ivColCategory => 'Categoría';

  @override
  String get ivColPrice => 'Precio';

  @override
  String get ivColCostPiece => 'Costo por pieza';

  @override
  String get ivColMargin => 'Margen';

  @override
  String get ivColUpdated => 'Actualizado';

  @override
  String get ivColSold => 'Vendidas 30 días';

  @override
  String get ivNoCost => 'Sin costo';

  @override
  String get ivCostsHelp =>
      'Escribe el costo y presiona Enter: se guarda solo. Vacío = sin costo. El margen usa el precio base.';

  @override
  String ivCostsApplied(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Costo guardado en $count presentaciones',
      one: 'Costo guardado en 1 presentación',
    );
    return '$_temp0';
  }

  @override
  String ivDaysAgo(Object n) {
    return 'hace $n d';
  }

  @override
  String get ivNoMatches => 'Nada coincide con el filtro.';

  @override
  String get ivCostInvalid => 'Escribe un costo válido, por ejemplo 4.50';

  @override
  String get updOpen => 'Actualizaciones de la Caja';

  @override
  String get updTitle => 'Actualizaciones de la Caja';

  @override
  String get updHow =>
      'Sube aquí la nueva versión de la Caja (archivo .apk). Cada tableta la descarga sola por Tailscale y la instala cuando no hay nadie vendiendo (sin cajero con sesión abierta, o entre 1:00 y 5:00). Luego se abre sola y vuelve al modo kiosko.';

  @override
  String get updNone => 'Aún no has subido ninguna versión.';

  @override
  String updLatest(String name, String code) {
    return 'Versión que se instala: $name ($code)';
  }

  @override
  String get updUpload => 'Subir nueva versión (.apk)';

  @override
  String get updUploaded =>
      'Versión subida. Las tabletas la instalarán en los próximos minutos.';

  @override
  String get updExists =>
      'Esa versión ya estaba subida. Sube una con número mayor.';

  @override
  String get updNotApk => 'El archivo no es la app de la Caja (.apk).';

  @override
  String get updTablets => 'Tabletas';

  @override
  String get updNoTablets => 'No hay tabletas activas.';

  @override
  String updDeviceTitle(String name, String branch) {
    return '$name · $branch';
  }

  @override
  String updDeviceLine(String version, String when) {
    return 'Versión $version · última conexión $when';
  }

  @override
  String get updUpToDate => 'Al día';

  @override
  String get updPending => 'Por actualizar';

  @override
  String get updDownloading => 'Descargando…';

  @override
  String get updWaiting => 'Esperando a que no haya venta';

  @override
  String get updInstalling => 'Instalando…';

  @override
  String updFailed(String message) {
    return 'Falló: $message';
  }

  @override
  String get updVersions => 'Versiones subidas';

  @override
  String updVersionLine(String name, String code, String mb) {
    return '$name ($code) · $mb MB';
  }

  @override
  String get updWithdraw => 'Retirar';

  @override
  String get updRestore => 'Volver a ofrecer';

  @override
  String get updWithdrawn => 'Retirada: ya no se ofrece';

  @override
  String updWithdrawTitle(String name) {
    return '¿Retirar la versión $name?';
  }

  @override
  String get updWithdrawMessage =>
      'Las tabletas que no la tengan ya no la instalarán. Las que ya la tienen se quedan con ella (Android no permite regresar a una versión anterior).';

  @override
  String get updCheckTooltip => 'Actualizar la app';

  @override
  String get updCheckTitle => 'Actualizar la app de la Caja';

  @override
  String updCheckCurrent(String version) {
    return 'Versión instalada: $version';
  }

  @override
  String get updCheckHow =>
      'La tableta busca actualizaciones sola cada 5 minutos y las instala cuando nadie tiene sesión abierta. Este botón lo hace ahora mismo: si hay una versión nueva en el servidor, la app se cierra, se instala y se abre sola en menos de un minuto.';

  @override
  String get updCheckNow => 'Buscar e instalar ahora';

  @override
  String get updCheckUpToDate =>
      'Ya tienes la versión más reciente que hay en el servidor.';

  @override
  String get updCheckInstalling =>
      'Instalando… la app se cerrará y se abrirá sola.';

  @override
  String get updCheckFailed =>
      'No se pudo instalar. Revisa el detalle en Administración → Dispositivos → Actualizaciones de la Caja.';

  @override
  String get updCheckError =>
      'No hay conexión con el servidor. Intenta de nuevo.';

  @override
  String tourStepOf(String header, int n, int total) {
    return '$header · PASO $n DE $total';
  }

  @override
  String get tourBack => 'Atrás';

  @override
  String get tourNext => 'Siguiente';

  @override
  String get tourDone => 'Terminar';

  @override
  String get tourSkip => 'Saltar recorrido';

  @override
  String get tourLater => 'Ahora no';

  @override
  String get tourWebHeader => 'PANEL';

  @override
  String get tourStockHeader => 'INVENTARIO';

  @override
  String get tourStockFilters => 'Sucursal y periodo';

  @override
  String get tourStockFiltersBody =>
      'Todo lo que ves en Inventario usa estos dos filtros. Con \"Últimos 30 días\" ves más datos.';

  @override
  String get tourStockTabs => 'Las pestañas';

  @override
  String get tourStockTabsBody =>
      'Resumen da las cifras clave; Existencias, lo que hay hoy; Movimientos, entradas y salidas; Merma, lo que se tiró; Transferencias, lo que va entre sucursales; Conteos, lo que se contó en la tableta; Costos, el costo de cada pieza.';

  @override
  String get tourStockContent => 'El detalle';

  @override
  String get tourStockContentBody =>
      'Cada pestaña muestra aquí sus cifras. Donde veas los botones Excel, CSV o PDF, exportas lo que estás viendo.';

  @override
  String tourTillHeader(String name) {
    return 'HOLA, $name';
  }

  @override
  String get tourTillGrid => 'Toca un producto';

  @override
  String get tourTillGridBody =>
      'Cada toque agrega una pieza al ticket. Mantén presionado para escribir la cantidad.';

  @override
  String get tourTillTicket => 'El ticket';

  @override
  String get tourTillTicketBody =>
      'Aquí ves lo que lleva el cliente y el total.';

  @override
  String get tourTillDiscount => 'Descuentos';

  @override
  String get tourTillDiscountBody =>
      'Si el descuento pasa de tu límite, la Caja pide que un gerente lo autorice con su PIN.';

  @override
  String get tourTillPay => 'Cobrar';

  @override
  String get tourTillPayBody =>
      'Cobra en efectivo: escribe lo que te dio el cliente, la Caja te dice el cambio y se imprime el ticket.';

  @override
  String get tourTillHelp => '¿Dudas?';

  @override
  String get tourTillHelpBody =>
      'Con este botón repites el recorrido cuando quieras.';

  @override
  String get tourTillStart => 'Empezar a vender';

  @override
  String get tillHelpTooltip => 'Ayuda y novedades';

  @override
  String get newsHeader => 'NOVEDADES';

  @override
  String newsWelcomeLabel(String version) {
    return 'NOVEDADES · CAJA $version';
  }

  @override
  String newsWelcomeTitle(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hola, $name. La Caja tiene $count cosas nuevas',
      one: 'Hola, $name. La Caja tiene 1 cosa nueva',
    );
    return '$_temp0';
  }

  @override
  String get newsShowMe => 'Ver dónde están (1 minuto)';

  @override
  String get newsLater => 'Después';

  @override
  String get newsFootnote =>
      'Funciona sin internet. Si eliges «Después», sale otra vez la próxima vez que entres. También está en el botón ? › Novedades.';

  @override
  String get newsMermaTitle => 'Merma desde la venta';

  @override
  String get newsMermaLine =>
      'Pan para un empleado o que salió mal, con su comprobante.';

  @override
  String get newsMermaStep => 'Merma, junto a Cobrar';

  @override
  String get newsMermaBody =>
      'Pon el pan en el ticket como siempre y toca «Merma» en lugar de Cobrar. No se cobra: descuenta el inventario y queda guardado con quién y por qué (para un empleado, salió mal, quemado, dañado).';

  @override
  String newsMermaNote(int pieces, String amount) {
    return 'Se imprime un comprobante de merma. Más de $pieces piezas o más de $amount pide el PIN del encargado o del dueño.';
  }

  @override
  String get newsBagsTitle => 'Pan frío en bolsa y Bolillo';

  @override
  String get newsBagsLine =>
      'Bolsa de 4 piezas a \$20 en «Pan frío». Bolillo nuevo en Salado.';

  @override
  String get newsBagsStep => 'Pan frío en bolsa';

  @override
  String get newsBagsBody =>
      'En la pestaña «Pan frío» está la Bolsa pan frío (4 pzas). El pan del día anterior ya solo se vende en bolsa; el número dice cuántas bolsas quedan.';

  @override
  String get newsBagsNote =>
      'Nuevo producto: Bolillo, en Salado. Al tocarlo eliges el precio: Cliente o Público.';

  @override
  String get newsCashTitle => 'Meter y sacar efectivo sin PIN';

  @override
  String newsCashLine(String limit) {
    return 'Hasta $limit por turno, con comprobante para firmar.';
  }

  @override
  String get newsCashStep => 'Meter y sacar efectivo, sin PIN';

  @override
  String newsCashBody(String limit) {
    return 'En Caja usa «Meter efectivo» o «Sacar efectivo». Ya no tienes que esperar al encargado: puedes sacar hasta $limit por turno. Se imprime un comprobante para que firme quien recibe.';
  }

  @override
  String get newsCashNote =>
      'Retiro a caja fuerte y depósito al banco no cuentan en el límite. Si pasas del límite y no hay encargado, puedes guardarlo como «Urgente» y decir por qué.';

  @override
  String get newsOrdersTitle => 'Pedidos sin internet';

  @override
  String get newsOrdersLine =>
      'Tomar y entregar pedidos aunque se caiga la conexión.';

  @override
  String get newsOrdersStep => 'Pedidos sin internet';

  @override
  String get newsOrdersBody =>
      'Si se va el internet, en Pedidos sigues dando de alta clientes, tomando pedidos y entregándolos. Todo se sube solo cuando regresa la conexión.';

  @override
  String get newsOrdersNote =>
      'La tableta guarda los pedidos de la sucursal cada vez que tiene internet, así los encuentras aunque se caiga la conexión.';

  @override
  String helpMenuNews(String version) {
    return 'Novedades · Caja $version';
  }

  @override
  String get helpMenuNewsDetail =>
      'Merma, pan frío en bolsa, efectivo sin PIN y más';

  @override
  String helpMenuNewsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nuevas',
      one: '1 nueva',
    );
    return '$_temp0';
  }

  @override
  String get helpMenuNewsSeen => 'Ya las viste';

  @override
  String get helpMenuSale => 'Recorrido de la venta';

  @override
  String get helpMenuSaleDetail => 'Cómo vender, paso a paso';

  @override
  String staffNewsColumn(String version) {
    return 'Novedades $version';
  }

  @override
  String staffNewsSeen(String date) {
    return 'Visto $date';
  }

  @override
  String get staffNewsSeenPlain => 'Visto';

  @override
  String get staffNewsPending => 'Pendiente';

  @override
  String get staffNewsNotApplicable => 'No aplica';

  @override
  String staffNewsSummary(int seen, int total) {
    return '$seen de $total personas ya vieron lo nuevo';
  }

  @override
  String get staffNewsHint =>
      'Cada quien ve solo lo que su puesto puede usar. Quien dijo «Después» lo ve otra vez al entrar.';

  @override
  String get profileMenu => 'Tu perfil y ayuda';

  @override
  String get helpTourPanel => 'Recorrido del panel';

  @override
  String get helpTourStockMenu => 'Recorrido de Inventario';

  @override
  String get tourNavReports =>
      'Lo más importante: cómo va el negocio. Ventas, ticket promedio, margen y lo más vendido, por periodo y sucursal; exporta a Excel o PDF.';

  @override
  String get tourNavSales =>
      'Cada venta con su folio, cajero y forma de pago. Busca por folio y abre una para ver su detalle o sus devoluciones.';

  @override
  String get tourNavShifts =>
      'Las aperturas y cortes de caja: lo esperado contra lo contado y las diferencias de cada cajero.';

  @override
  String get tourNavOrders =>
      'Los pedidos por encargo: qué se entrega, cuándo y cuánto falta por cobrar.';

  @override
  String get tourNavStock =>
      'Lo que hay en cada sucursal, la merma, las transferencias, los conteos y los costos. Tiene su propio recorrido al entrar.';

  @override
  String get tourNavCatalog =>
      'Productos, presentaciones, precios y costos. Lo que cambias aquí llega solo a las tabletas.';

  @override
  String get tourNavDayOld =>
      'Cómo baja el precio del pan de días anteriores hasta volverse merma, y cuánto se vendió así.';

  @override
  String get tourNavOven =>
      'El servicio de horno para clientes: qué sucursales reciben platillos y cuánto se cobra (base más precio por kilo).';

  @override
  String get tourNavBranches =>
      'Tus sucursales con su dirección y teléfono, que salen en el ticket.';

  @override
  String get tourNavStaff =>
      'Cada persona, su puesto y su PIN de la tableta. El puesto decide qué puede hacer.';

  @override
  String get tourNavDevices =>
      'Da de alta tabletas con un código, ve qué versión tiene cada una y sube las actualizaciones de la Caja.';

  @override
  String get tourNavAudit =>
      'Quién hizo qué y cuándo: descuentos, devoluciones, cambios de precio y más.';

  @override
  String get tourNavTicket =>
      'Nombre, datos fiscales, logo y mensaje que salen en el ticket impreso.';

  @override
  String get tourNavSync =>
      '¿Está todo en el servidor? Una tarjeta por tableta y lo que el servidor no pudo guardar.';

  @override
  String get tourProfile => 'Tu perfil';

  @override
  String get tourProfileBody =>
      'Tócalo para repetir este recorrido o el de Inventario, o para cerrar sesión.';

  @override
  String licenseTills(int used, int total) {
    return 'Cajas: $used de $total';
  }

  @override
  String licenseTillsUnlimited(int used) {
    return 'Cajas: $used';
  }

  @override
  String licensePhones(int used, int total) {
    return 'Celulares de producción: $used de $total';
  }

  @override
  String licensePhonesUnlimited(int used) {
    return 'Celulares de producción: $used (sin límite)';
  }

  @override
  String licenseCustomer(String customer) {
    return 'Licencia de $customer';
  }

  @override
  String get licenseMissing =>
      'Sin licencia válida: solo se permite 1 caja. Contacta a tu proveedor.';

  @override
  String get licenseTillsFull =>
      'Ya usas todas las cajas de tu licencia. Para agregar otra, revoca una que ya no uses o contacta a tu proveedor.';

  @override
  String get licenseLimitTill =>
      'Tu licencia no permite más cajas. Revoca una que ya no uses o contacta a tu proveedor.';

  @override
  String get licenseLimitPhone =>
      'Tu licencia no permite más celulares de producción.';

  @override
  String get enrollmentLicenseLimit =>
      'La licencia de este servidor ya no tiene lugar para otro dispositivo de este tipo. Pide al administrador que revise Dispositivos.';

  @override
  String get dlTitle => 'Descargar Cowbread POS';

  @override
  String dlVersion(String version) {
    return 'Versión $version';
  }

  @override
  String get dlNone =>
      'Todavía no hay una versión para descargar. El administrador la sube en Dispositivos.';

  @override
  String get dlError => 'No se pudo consultar la versión. Revisa la conexión.';

  @override
  String get dlButton => 'Descargar la app';

  @override
  String get dlScan =>
      '¿Desde otro dispositivo? Escanea este código con su cámara:';

  @override
  String get dlStepsTitle => 'Cómo instalarla';

  @override
  String get dlStep1 =>
      'Descarga el archivo desde esta página y ábrelo. Si Android lo pide, permite instalar apps de este origen.';

  @override
  String get dlStep2 => 'Toca Instalar y abre Cowbread POS.';

  @override
  String get dlStep3 =>
      'Pide al administrador un código en Dispositivos: de caja (sin kiosco) o de celular de producción.';

  @override
  String get dlStep4 =>
      'Escribe el código en la app. Cada persona entra con su PIN. En una caja, el dueño activa el modo kiosco desde la app.';

  @override
  String get dlKioskNote =>
      'El kiosco se activa desde la app al final, por eso Tailscale va primero: con el kiosco puesto ya no se puede instalar.';

  @override
  String get devicesDownload => 'Descargar app';

  @override
  String get kioskQrOption => 'Con modo kiosco (QR)';

  @override
  String get kioskQrOptionHint =>
      'En prueba: solo para una tableta reseteada de fábrica que llegue al servidor sin Tailscale. Por ahora deja esta opción sin marcar: instala Tailscale y la app (página Descargar app) y usa el código de 8 letras.';

  @override
  String get devicePhoneHint =>
      'Para el celular de un panadero: sin kiosco y solo producción. Se descarga en /descargar y se da de alta con el código.';

  @override
  String kioskQrTitle(String name) {
    return 'QR de kiosco para $name';
  }

  @override
  String kioskQrExpires(String time) {
    return 'Válido hasta $time, para una sola tableta.';
  }

  @override
  String get kioskQrStep1 =>
      'Resetea la tableta de fábrica (o usa una nueva) y enciéndela.';

  @override
  String get kioskQrStep2 =>
      'En la primera pantalla de bienvenida, toca 6 veces en el mismo lugar: se abre la cámara.';

  @override
  String get kioskQrStep3 =>
      'Escanea este código. La tableta se conecta, descarga Cowbread POS y la deja como administradora del equipo.';

  @override
  String get kioskQrStep4 =>
      'Al terminar, la app se da de alta sola y queda en modo kiosco. Cada persona entra con su PIN.';

  @override
  String get kioskQrWarning =>
      'Resetear de fábrica borra todo lo que tenga la tableta.';

  @override
  String get kioskQrWifi => 'Red Wi-Fi (opcional)';

  @override
  String get kioskQrWifiPassword => 'Contraseña del Wi-Fi';

  @override
  String get kioskQrServer => 'Dirección del servidor';

  @override
  String get kioskQrServerHint =>
      'La tableta nueva debe poder abrir esta dirección desde su Wi-Fi, sin Tailscale: por ejemplo, la de la laptop en la red de la panadería.';

  @override
  String get dlStepTailscale =>
      'Primero instala Tailscale desde la Play Store, entra con la cuenta de la panadería y activa «VPN siempre activa» en Ajustes → Red → VPN. Sin Tailscale la app no llega al servidor.';

  @override
  String get deviceTillHint =>
      'Orden en la tableta: 1) Tailscale, 2) la app desde «Descargar app», 3) este código, 4) el dueño activa el kiosco desde la app.';

  @override
  String get staffPasswordConfirm => 'Confirmar contraseña';

  @override
  String get staffPasswordMismatch => 'Las contraseñas no coinciden';

  @override
  String get showPassword => 'Mostrar contraseña';

  @override
  String get hidePassword => 'Ocultar contraseña';

  @override
  String rpAheadOfNormal(int pct, String weekday) {
    return 'Vas $pct% arriba de un $weekday normal a esta hora';
  }

  @override
  String rpBehindOfNormal(int pct, String weekday) {
    return 'Vas $pct% abajo de un $weekday normal a esta hora';
  }

  @override
  String rpLikeNormal(String weekday) {
    return 'Vas igual que un $weekday normal a esta hora';
  }

  @override
  String rpClosedAhead(int pct, String weekday) {
    return 'Cerró $pct% arriba de un $weekday normal';
  }

  @override
  String rpClosedBehind(int pct, String weekday) {
    return 'Cerró $pct% abajo de un $weekday normal';
  }

  @override
  String rpClosedLike(String weekday) {
    return 'Cerró igual que un $weekday normal';
  }

  @override
  String get rpNormalRange => 'Rango de las últimas 4 semanas';

  @override
  String get rpEstimatedClose => 'Estimado al cierre';

  @override
  String get rpEstimatedCloseLabel => 'Cierre estimado';

  @override
  String rpNowAt(String time) {
    return 'ahora $time';
  }

  @override
  String rpTipAt(int hour) {
    return 'A las $hour:00';
  }

  @override
  String rpTipToday(String amount) {
    return 'Hoy $amount';
  }

  @override
  String rpTipNormal(String amount) {
    return 'Normal $amount';
  }

  @override
  String get rpMiniBars =>
      'El mismo día de las últimas 8 semanas y hoy, a la misma hora';

  @override
  String rpLastWeekEmpty(String weekday) {
    return '$weekday pasado sin ventas';
  }

  @override
  String rpLastWeekWas(String weekday, String value) {
    return '$weekday pasado: $value';
  }

  @override
  String rpNormalWas(String value) {
    return 'normal: $value';
  }

  @override
  String get rpFirstWeek => 'primera semana, sin comparación';

  @override
  String rpNoSalesYet(String weekday, String amount) {
    return 'Aún no hay ventas hoy. Un $weekday normal a esta hora lleva $amount.';
  }

  @override
  String get rpNoSalesDay => 'Este día no tuvo ventas.';

  @override
  String get rpSyncHint =>
      '¿Las tabletas ya vendieron? Revisa que estén conectadas: las ventas que no se han enviado no aparecen aquí.';

  @override
  String rpFirstWeekNote(String weekday, String date) {
    return 'Primer $weekday con ventas: las comparaciones empiezan el $date.';
  }

  @override
  String get rpEmptyTitle => 'Aún no hay ventas para comparar';

  @override
  String rpEmptyBody(String weekday) {
    return 'Se necesita al menos un $weekday con ventas para saber cómo es un día normal. Cuando haya ventas, aquí verás cómo va el día hora por hora.';
  }

  @override
  String get rpHeatEmpty => 'Aparece cuando haya una semana de ventas.';

  @override
  String get navTillReports => 'Reportes';

  @override
  String get trTabProducts => 'Ventas por producto';

  @override
  String get trPickDate => 'Elegir fecha';

  @override
  String get trPrint => 'Imprimir resumen';

  @override
  String get trPrinted => 'Resumen impreso.';

  @override
  String get trTicketTitle => 'RESUMEN';

  @override
  String get trSold => 'VENDIDO';

  @override
  String get trPieces => 'Piezas';

  @override
  String get trByShift => 'POR TURNO';

  @override
  String get trTopProducts => 'LO MÁS VENDIDO';

  @override
  String get trRefunds => 'Devoluciones';

  @override
  String get trShiftOpen => 'abierto';

  @override
  String get trBalanced => 'cuadró';

  @override
  String get trCashNow => 'Caja ahora';

  @override
  String get trNoOpenShift => 'No hay turno abierto en esta sucursal.';

  @override
  String get trShiftSales => 'Ventas del turno';

  @override
  String get trFloat => 'Fondo';

  @override
  String get trExpected => 'Debe haber';

  @override
  String trPrintedBy(String name, String at) {
    return 'Impreso por $name · $at';
  }

  @override
  String trShort(String amount) {
    return 'faltó $amount';
  }

  @override
  String trOver(String amount) {
    return 'sobró $amount';
  }

  @override
  String trShiftSince(String till, String name, String time) {
    return '$till · $name · desde $time';
  }

  @override
  String trShiftsToReview(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count turnos con diferencia por revisar',
      one: '1 turno con diferencia por revisar',
    );
    return '$_temp0';
  }

  @override
  String get lrNoOpenShift => 'No hay turno abierto en esta tableta.';

  @override
  String lrShiftSince(String name, String time) {
    return '$name · desde $time';
  }

  @override
  String lrReviewedBy(String name) {
    return 'Revisado por $name';
  }

  @override
  String trShiftWho(String name, String till) {
    return '$name · $till';
  }

  @override
  String trShiftWhen(String day, String from, String to) {
    return '$day · $from–$to';
  }

  @override
  String get adminFilters => 'Filtros';

  @override
  String get adminFiltersClear => 'Quitar todos';

  @override
  String get adminFiltersDone => 'Listo';

  @override
  String get navMore => 'Más';

  @override
  String get navMoreTitle => 'Más secciones';

  @override
  String get salesFilterPeriod => 'Periodo';

  @override
  String get salesFilterStatus => 'Estado';

  @override
  String get wasteReasonEmployee => 'Para empleado';

  @override
  String get wasteReasonDefective => 'Salió mal';

  @override
  String get invReasonEmployeeHint => 'Pan que se le da a un empleado';

  @override
  String get invReasonDefectiveHint => 'Crudo, deforme, mala masa';

  @override
  String get mermaButton => 'Merma';

  @override
  String get mermaTitle => 'Registrar merma';

  @override
  String get mermaSubtitle =>
      'No se cobra. Descuenta inventario y queda guardado con quién y por qué.';

  @override
  String get mermaWhy => '¿Por qué?';

  @override
  String get mermaWho => '¿Para quién?';

  @override
  String get mermaOther => 'Otra persona…';

  @override
  String get mermaOtherName => 'Nombre de la persona';

  @override
  String get mermaNote => 'Nota (opcional)';

  @override
  String get mermaNoteHint => 'Ej. lo autorizó el dueño';

  @override
  String get mermaLines => 'Pan elegido';

  @override
  String get mermaValue => 'Valor a precio de venta';

  @override
  String get mermaCharged => 'Se cobra: \$0.00 · No entra a la caja';

  @override
  String get mermaPrint => 'Imprimir comprobante';

  @override
  String get mermaSave => 'Registrar merma';

  @override
  String get mermaBack => 'Volver a la venta';

  @override
  String mermaBigHint(int pieces, String amount) {
    return 'Más de $pieces piezas o más de $amount pide el PIN del gerente o del dueño.';
  }

  @override
  String get mermaOffline =>
      'Funciona sin internet: se sube sola cuando regresa la conexión.';

  @override
  String get mermaPickReason => 'Elige por qué';

  @override
  String get mermaPickWho => 'Elige para quién';

  @override
  String mermaSaved(String folio) {
    return 'Merma registrada · $folio';
  }

  @override
  String mermaPrintFailed(String folio) {
    return 'Merma registrada · $folio. No se pudo imprimir el comprobante.';
  }

  @override
  String get mermaSlipTitle => 'COMPROBANTE DE MERMA';

  @override
  String get mermaSlipNotSale => 'NO ES VENTA · \$0.00';

  @override
  String mermaSlipFolio(String folio) {
    return 'Folio: $folio';
  }

  @override
  String mermaSlipBy(String name) {
    return 'Registró: $name';
  }

  @override
  String mermaSlipReason(String reason) {
    return 'Motivo: $reason';
  }

  @override
  String mermaSlipTo(String name) {
    return 'Entregado a: $name';
  }

  @override
  String mermaSlipNote(String note) {
    return 'Nota: $note';
  }

  @override
  String mermaSlipApproved(String name) {
    return 'Autorizó: $name';
  }

  @override
  String get mermaSlipHeader => 'CANT PRODUCTO';

  @override
  String get mermaSlipValueCol => 'VALOR';

  @override
  String get mermaSlipPieces => 'Piezas';

  @override
  String get mermaSlipValue => 'Valor de venta';

  @override
  String get mermaSlipCharged => 'COBRADO';

  @override
  String get mermaSlipSignature => 'Firma de quien recibe';

  @override
  String get mermaSlipAuthorized => 'Autorizó';

  @override
  String get rpWaste => 'Merma';

  @override
  String get rpWasteNone => 'No hay merma en estas fechas.';

  @override
  String get rpWasteEmployees => 'Pan para empleados';

  @override
  String rpWasteTimes(int count, int pieces) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count veces',
      one: '1 vez',
    );
    return '$_temp0 · $pieces pzas';
  }

  @override
  String rpWastePieces(int pieces) {
    return '$pieces pzas';
  }

  @override
  String get ivWasteByPerson => 'Pan para empleados, por persona';

  @override
  String get ivWasteByPersonHint =>
      'Valor a precio de venta; costo solo si el producto lo tiene capturado.';

  @override
  String get ivWastePerson => 'Empleado';

  @override
  String get ivWasteTimes => 'Veces';

  @override
  String get ivWasteValue => 'Valor de venta';

  @override
  String get ivWasteRecordedBy => 'Lo registró';

  @override
  String get ivWastePiecesCol => 'Piezas';

  @override
  String get ivWasteCostCol => 'Costo';

  @override
  String mermaLine(int count, String name) {
    return '$count × $name';
  }

  @override
  String ivWasteFor(String name) {
    return 'Para $name';
  }

  @override
  String get cashSlipTitle => 'COMPROBANTE DE SALIDA';

  @override
  String cashSlipFolio(String folio) {
    return 'Folio $folio';
  }

  @override
  String get cashSlipDate => 'Fecha';

  @override
  String get cashSlipShift => 'Turno';

  @override
  String cashSlipShiftOpened(String at) {
    return 'abierto $at';
  }

  @override
  String get cashSlipReason => 'Motivo';

  @override
  String cashSlipWhat(String what) {
    return 'Qué: $what';
  }

  @override
  String cashSlipReceived(String name) {
    return 'Recibió: $name';
  }

  @override
  String cashSlipGiven(String name) {
    return 'Entregó: $name';
  }

  @override
  String get cashSlipAmount => 'CANTIDAD';

  @override
  String get cashSlipUrgent => '*** URGENTE ***';

  @override
  String cashSlipUrgentWhy(String why) {
    return 'Por qué: $why';
  }

  @override
  String get cashSlipToReview => 'Sin PIN · Por revisar del dueño';

  @override
  String get cashSlipSignReceived => 'Firma de quien recibe';

  @override
  String get cashSlipSignGiven => 'Firma de quien entrega';

  @override
  String get cashSlipKeep => 'Guarde este papel en la caja.';

  @override
  String get npHintDropFree => 'Sin PIN · no cuenta';

  @override
  String get npHintDropPin => 'Con PIN';

  @override
  String get npWhoReceived => '¿Quién recibió el dinero? (obligatorio)';

  @override
  String get npSlipNotice =>
      'Se imprime un comprobante para que firme quien recibe. El dueño lo verá en Turnos como «Por revisar».';

  @override
  String get npOverNotice =>
      'Esta salida pasa del límite sin PIN: al guardar se pide el PIN del encargado o dueño, o se guarda como Urgente.';

  @override
  String get npInNotice => 'Sin PIN. El dueño lo verá en Turnos como aviso.';

  @override
  String get npInPinNotice =>
      'El dueño pide PIN del encargado para meter dinero.';

  @override
  String get npSaveAndPrint => 'Guardar e imprimir comprobante';

  @override
  String npOnBehalf(String name) {
    return 'Sin PIN. Queda a nombre de: $name';
  }

  @override
  String get npBadgeIn => 'Sin PIN · queda como aviso';

  @override
  String get npBadgeInPin => 'Meter dinero pide PIN';

  @override
  String get npBadgeDrop => 'Sin PIN · no cuenta en el límite';

  @override
  String get npBadgeDropPin => 'Con PIN del encargado';

  @override
  String npBadgeLeft(String left, String limit) {
    return 'Sin PIN · te quedan $left de $limit en este turno';
  }

  @override
  String get npOverTitle => 'Esta salida pasa del límite sin PIN';

  @override
  String get npOverTitleDrop => 'Esta salida necesita PIN';

  @override
  String npOverWhat(String reason, String amount) {
    return '$reason de $amount.';
  }

  @override
  String npOverWhatTo(String reason, String amount, String payee) {
    return '$reason de $amount a «$payee».';
  }

  @override
  String npOverLeft(String left) {
    return 'En este turno puedes sacar hasta $left más sin PIN.';
  }

  @override
  String get npAskPin => 'Pedir PIN del encargado o dueño';

  @override
  String get npAskPinDetail =>
      'Como siempre. Funciona sin internet si ya entró en esta tableta.';

  @override
  String get npUrgent => 'No hay encargado: guardar como Urgente';

  @override
  String get npUrgentDetail =>
      'Se guarda sin PIN, sale primero en la lista del dueño y él decide si estuvo bien.';

  @override
  String get npUrgentWhy => '¿Por qué no podía esperar? (obligatorio)';

  @override
  String get npUrgentWhyMissing => 'Escribe por qué no podía esperar';

  @override
  String get npUrgentPrints =>
      'Se imprime el comprobante con la leyenda URGENTE para que firme quien recibe.';

  @override
  String get npUrgentSave => 'Guardar como Urgente e imprimir';

  @override
  String npSlipPrinted(String folio) {
    return 'Salida guardada. Comprobante $folio impreso.';
  }

  @override
  String npSlipNotPrinted(String folio) {
    return 'Salida guardada ($folio), pero no se imprimió el comprobante.';
  }

  @override
  String get npReprint => 'Reimprimir';

  @override
  String get npTag => 'Sin PIN';

  @override
  String get npTagUrgent => 'Urgente';

  @override
  String get npStateUrgent => 'Urgente';

  @override
  String get npStatePending => 'Por revisar';

  @override
  String get npStateNotice => 'Aviso';

  @override
  String get npStateReviewed => 'Revisado';

  @override
  String get npStateUnauthorized => 'No autorizado';

  @override
  String get npEmpty => 'No hay movimientos sin PIN por revisar.';

  @override
  String get npListHint =>
      'Las entradas sin PIN solo se muestran como aviso. Las salidas con PIN no aparecen aquí: ya las aprobó alguien.';

  @override
  String get npPickOne => 'Elige un movimiento para ver el detalle.';

  @override
  String get npDetailReason => 'Motivo';

  @override
  String get npDetailWhat => 'Qué';

  @override
  String get npDetailReceived => 'Recibió';

  @override
  String get npDetailGiven => 'Entregó';

  @override
  String get npDetailWhen => 'Cuándo';

  @override
  String npDetailShift(String at) {
    return 'turno abierto $at';
  }

  @override
  String get npDetailWhyUrgent => 'Por qué urgente';

  @override
  String get npDetailRules => 'Reglas';

  @override
  String get npDetailOutside =>
      'Fuera de lo que permites sin PIN (pasó del límite o la opción estaba apagada)';

  @override
  String npDetailFolio(String folio) {
    return 'Folio $folio';
  }

  @override
  String npReviewedBy(String name, String at) {
    return 'Revisado por $name · $at';
  }

  @override
  String get npOwnerNote => 'Nota del dueño (opcional)';

  @override
  String get npMarkReviewed => 'Marcar como revisado';

  @override
  String get npMarkUnauthorized => 'No estuvo bien: marcar como no autorizado';

  @override
  String get npStaysInHistory =>
      'Queda en el historial del cajero con tu nota. El dinero ya salió; el corte no cambia.';

  @override
  String get npAlreadyReviewed => 'Alguien ya revisó este movimiento.';

  @override
  String get npTabTitle => 'Movimientos sin PIN';

  @override
  String get npTabHint =>
      'Lo que el cajero hizo sin PIN del encargado. Urgente primero.';

  @override
  String get npShowReviewed => 'Ver también los revisados';

  @override
  String get npToReview => 'Por revisar';

  @override
  String get npSettings => 'Ajustes de caja';

  @override
  String get ltTabCash => 'Caja';

  @override
  String get crTitle => 'Lo que el cajero puede hacer sin PIN';

  @override
  String get crIntro =>
      'Para cuando en la panadería solo están el cajero y el panadero. Todo lo que se haga sin PIN queda «Por revisar» en Turnos. Funciona igual sin internet: la tableta lleva la cuenta del turno.';

  @override
  String get crIntroLight =>
      'Para cuando en la panadería solo están el cajero y el panadero. Todo lo que se haga sin PIN queda «Por revisar» aquí, en Administrar › Caja.';

  @override
  String get crCashIn => 'Meter dinero sin PIN';

  @override
  String get crCashInDetail =>
      'Fondo de cambio, regreso de cambio u otro. Siempre con motivo.';

  @override
  String get crCashOut => 'Sacar dinero sin PIN';

  @override
  String get crCashOutDetail =>
      'Compras, pagos a personas y proveedores. Pide a quién se le dio e imprime comprobante. 0 lo apaga.';

  @override
  String get crUpTo => 'hasta';

  @override
  String get crPerShift => 'por turno';

  @override
  String get crSafeDrop => 'Retiro a caja fuerte sin PIN';

  @override
  String get crSafeDropDetail =>
      'No cuenta en el límite: el dinero sigue en la panadería. Sigue el aviso al pasar de \$3,000.';

  @override
  String get crBankDrop => 'Depósito al banco sin PIN';

  @override
  String get crBankDropDetail =>
      'No cuenta en el límite. Pide quién lo llevó e imprime comprobante.';

  @override
  String get crUrgent => 'Permitir «Urgente» si no hay encargado';

  @override
  String get crUrgentDetail =>
      'Para salidas arriba del límite que no pueden esperar. Sale primero en Por revisar.';

  @override
  String get crMerma => 'Merma sin PIN';

  @override
  String get crMermaDetail =>
      'El límite del botón «Merma» de Caja y de Inventario: arriba de esto se pide PIN.';

  @override
  String get crPiecesOr => 'pzas o';

  @override
  String get crAlwaysPin =>
      'Siempre con PIN, como hoy: devoluciones, cancelar una venta ya cobrada y descuentos sobre el límite. El cajero nunca ve cuánto debería haber en la caja; solo ve cuánto le queda del límite sin PIN.';

  @override
  String get crInvalid => 'Revisa las cantidades: solo números, sin negativos.';

  @override
  String get crSave => 'Guardar';

  @override
  String get crSaved => 'Guardado. Las tabletas lo reciben al sincronizar.';

  @override
  String get crSavedLight => 'Guardado en esta tableta.';

  @override
  String npToReviewCount(int count) {
    return 'Por revisar · $count';
  }

  @override
  String npQuoted(String text) {
    return '«$text»';
  }
}
