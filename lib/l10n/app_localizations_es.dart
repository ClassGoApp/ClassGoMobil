// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appName => 'ClassGo';

  @override
  String get language => 'Idioma';

  @override
  String get spanish => 'Español';

  @override
  String get english => 'English';

  @override
  String get selectLanguage => 'Seleccionar idioma';

  @override
  String get welcome => '¡Bienvenido!';

  @override
  String get login => 'Iniciar sesión';

  @override
  String get register => 'Registrarse';

  @override
  String get settings => 'Configuración';

  @override
  String get findTutors => 'Encuentra tutores\npara tus materias';

  @override
  String get searchSubjectHint => '¿En qué materia necesitas ayuda?';

  @override
  String get instantTutor => 'Tutor Instantáneo';

  @override
  String get scheduleTutoring => 'Agendar\nTutoría';

  @override
  String get exploreTutors => 'Explorar\nTutores';

  @override
  String get weAreWithYou => '¡Te acompañamos!';

  @override
  String get findIdealTutor =>
      'Encuentra al tutor ideal para ti y alcanza tus metas hoy mismo.';

  @override
  String get ourAlliances => 'Nuestras\nAlianzas';

  @override
  String get institutions => 'Instituciones';

  @override
  String get needHelp => '¿Necesitas\nAyuda?';

  @override
  String get support247 => 'Soporte 24/7';

  @override
  String get exploreSubjects => 'Explorar Materias';

  @override
  String get instantTutorDrawer => 'Tutor al instante';

  @override
  String get searchTutorsDrawer => 'Buscar Tutores';

  @override
  String get aboutUs => 'Sobre Nosotros';

  @override
  String get questions => 'Preguntas';

  @override
  String get logIn => 'Iniciar Sesión';

  @override
  String get accessToInstantTutorTitle => 'Acceso a Tutor al Instante';

  @override
  String get accessToInstantTutorMessage =>
      'Para acceder a tutorías instantáneas, necesitas iniciar sesión en tu cuenta.';

  @override
  String get scheduleTutoringTitle => 'Agendar Tutoría';

  @override
  String get scheduleTutoringMessage =>
      'Para agendar una clase con un tutor, necesitas iniciar sesión.';

  @override
  String get categoryAccounting => 'Contabilidad';

  @override
  String get categoryChemistry => 'Química';

  @override
  String get categoryProgramming => 'Programación';

  @override
  String get categoryEnglish => 'Inglés';

  @override
  String get categoryExactSciences => 'Ciencias Exactas';

  @override
  String get categoryMusic => 'Música';

  @override
  String get calendarTitle => 'Mi Calendario';

  @override
  String get googleCalendarTitle => 'Google Calendar';

  @override
  String get googleCalendarConnectSubtitle =>
      'Conecta tu calendario para sincronizar tus tutorías';

  @override
  String get googleCalendarConnected => 'Conectado';

  @override
  String get googleCalendarNotConnected => 'Sin conectar';

  @override
  String get googleCalendarConnectButton => 'Conectar';

  @override
  String get googleCalendarDisconnectButton => 'Desconectar';

  @override
  String get googleCalendarConnecting => 'Conectando...';

  @override
  String get googleCalendarBrowserHint =>
      'Completa la conexión en el navegador y vuelve a la app';

  @override
  String get googleCalendarError => 'No se pudo conectar con Google Calendar';

  @override
  String get googleCalendarDisconnected => 'Google Calendar desconectado';

  @override
  String get googleCalendarRequired =>
      'Conecta tu Google Calendar para continuar';

  @override
  String get historyTitle => 'Historial de Tutorías';

  @override
  String get addSubject => 'AÑADIR MATERIA';

  @override
  String get subjectLabel => 'MATERIA';

  @override
  String get addSubjectHint => 'Agrega tu próxima materia...';

  @override
  String get noTutoringsDay => 'No hay tutorías para este día';

  @override
  String get noTutoringsDisplay => 'No hay tutorías para mostrar';

  @override
  String get tutoringLabel => 'Tutoría';

  @override
  String get statusLabel => 'Estado:';

  @override
  String dateRange(String start, String end) {
    return 'Del $start al $end';
  }

  @override
  String tutoringsOnDate(String date) {
    return 'Tutorías del $date';
  }

  @override
  String get quickActions => 'Acciones Rápidas';

  @override
  String get searchTutors => 'Buscar Tutores';

  @override
  String get findExperts => 'Encuentra expertos';

  @override
  String get myBookings => 'Mis Reservas';

  @override
  String get viewSessions => 'Ver sesiones';

  @override
  String get favorites => 'Favoritos';

  @override
  String get favoriteTutors => 'Tutores Favoritos';

  @override
  String get profile => 'Perfil';

  @override
  String get profileSettings => 'Ajustes del perfil';

  @override
  String get noRecentBookings => 'No tienes reservas recientes';

  @override
  String get recentBookings => 'Reservas Recientes';

  @override
  String get myProfile => 'Mi Perfil';

  @override
  String get student => 'Estudiante';

  @override
  String get editProfile => 'EDITAR';

  @override
  String get editProfileSubtitle => 'Modificar información personal';

  @override
  String get edit => 'Editar';

  @override
  String get pricePerTutoring => 'PRECIO POR TUTORÍA';

  @override
  String pricePerTutoringDetails(String _price) {
    return '$_price Bs / 20min.';
  }

  @override
  String get definePrice => 'Definir Precio';

  @override
  String get enterTutoringAmount =>
      'Ingresa el monto que cobrarás por 20 minutos de tutoría.';

  @override
  String get priceSuffix => 'Bs / 20min';

  @override
  String get savePrice => 'GUARDAR PRECIO';

  @override
  String get rateUpdatedSuccessfully => 'Tarifa actualizada correctamente';

  @override
  String get updateYourData => 'Actualiza tus datos';

  @override
  String get saveChanges => 'Guardar cambios';

  @override
  String get firstName => 'Nombre';

  @override
  String get yourFirstName => 'Tu nombre';

  @override
  String get lastName => 'Apellido';

  @override
  String get yourLastName => 'Tu apellido';

  @override
  String get cellphone => 'Celular';

  @override
  String get enterYourCellphone => 'Ingresa tu número de celular';

  @override
  String get description => 'Descripción';

  @override
  String get tellUsAboutYou => 'Cuéntanos algo sobre ti ...';

  @override
  String get verifiedTutor => 'Tutor verificado';

  @override
  String get pendingVerification => 'Pendiente de verificación';

  @override
  String get presentationVideoOptional => 'Video de presentación (Opcional)';

  @override
  String get video => 'Video';

  @override
  String get uploading => 'Subiendo';

  @override
  String get processing => 'Procesando...';

  @override
  String get updating => 'Actualizando...';

  @override
  String get changeVideo => 'Cambiar Video';

  @override
  String get saving => 'Guardando...';

  @override
  String get requiredField => 'Requerido';

  @override
  String get accountSettings => 'Configuración de Cuenta';

  @override
  String get accountSettingsSubtitle => 'Cambiar contraseña y configuración';

  @override
  String get help => 'Ayuda';

  @override
  String get helpSubtitle => 'Centro de ayuda y soporte';

  @override
  String get logout => 'Cerrar Sesión';

  @override
  String get logoutSubtitle => 'Salir de la aplicación';

  @override
  String get logoutConfirm => '¿Estás seguro de que quieres cerrar sesión?';

  @override
  String get cancel => 'Cancelar';

  @override
  String get logoutError => 'Error al cerrar sesión';

  @override
  String get loginToAccessProfile => 'Inicia sesión para acceder a tu perfil';

  @override
  String get loginToAccessProfileDesc =>
      'Revisa tu historial, estadísticas, pagos y configuración personal.';

  @override
  String get noSort => 'Sin ordenar';

  @override
  String get nameAZ => 'Nombre (A-Z)';

  @override
  String get nameZA => 'Nombre (Z-A)';

  @override
  String get subjectAZ => 'Materia (A-Z)';

  @override
  String get subjectZA => 'Materia (Z-A)';

  @override
  String get tutorsFor => 'tutores para';

  @override
  String tutorsFound(int total) {
    return '$total tutores encontrados';
  }

  @override
  String get subject => 'Materia';

  @override
  String get tutor => 'Tutor';

  @override
  String get sort => 'Ordenar';

  @override
  String get noTutorsAvailable => 'No hay tutores disponibles';

  @override
  String get tutorRemovedFromFavorites => 'Tutor eliminado de favoritos';

  @override
  String get tutorAddedToFavorites => 'Tutor agregado a favoritos';

  @override
  String get favoriteError => 'No se pudo eliminar/añadir de favoritos';

  @override
  String get loginRequired => '¡Inicio de sesión requerido!';

  @override
  String get loginRequiredMessage => 'Necesitas estar logeado para ingresar';

  @override
  String get goToLogin => 'Ir al Login';

  @override
  String get noFavoriteTutors => 'Aún no tienes tutores favoritos';

  @override
  String get noFavoriteTutorsDesc =>
      'Guarda tutores que te gusten para encontrarlos rápidamente.';

  @override
  String get noDescriptionAvailable => 'No hay descripción disponible.';

  @override
  String get teachingPhilosophy => 'Filosofía de enseñanza';

  @override
  String get qrPaymentMethod => 'Método de Pago QR';

  @override
  String get legal => 'Legal';

  @override
  String get termsAndConditions => 'términos y condiciones';

  @override
  String get pendingTermsAndConditions => 'Términos y condiciones pendientes';

  @override
  String get noNameAvailable => 'No hay nombre disponible';

  @override
  String get notSpecified => 'No especificada';

  @override
  String get classes20Min => 'Clases de 20 minutos';

  @override
  String get noName => 'Sin nombre';

  @override
  String get reservations => 'Reservaciones';

  @override
  String get newReservation => 'Nueva reserva';

  @override
  String get createNewReservation => 'Crear nueva reserva para';

  @override
  String get selected => 'Seleccionado';

  @override
  String get noReservationsForDate => 'No hay reservas para esta fecha';

  @override
  String get reservation => 'Reserva';

  @override
  String get passwordSettings => 'Configuración de Contraseña';

  @override
  String get changePassword => 'Cambiar contraseña';

  @override
  String get newPassword => 'Nueva contraseña';

  @override
  String get confirmPassword => 'Confirmar contraseña';

  @override
  String get update => 'Actualizar';

  @override
  String get passwordRequired => 'El campo de contraseña es requerido.';

  @override
  String get passwordLengthError =>
      'El campo de contraseña debe tener al menos 8 caracteres.';

  @override
  String get confirmPasswordRequired =>
      'El campo de confirmación es requerido.';

  @override
  String get passwordMismatch =>
      'El campo de confirmación debe coincidir con la contraseña.';

  @override
  String passwordUpdateError(Object error) {
    return 'La contraseña no se actualizó, por favor inténtalo de nuevo: $error';
  }

  @override
  String get helpCenter => 'Centro de Ayuda';

  @override
  String get tugoHelpMessage =>
      '¡Hola! Soy Tugo. Estoy aquí para resolver todas tus dudas sobre ClassGo. ¿Cómo puedo ayudarte?';

  @override
  String get users => 'Usuarios';

  @override
  String get students => 'Estudiantes';

  @override
  String get tutors => 'Tutores';

  @override
  String get directContact => 'Contacto Directo';

  @override
  String get email => 'Correo';

  @override
  String get whatsapp => 'WhatsApp';

  @override
  String get faqStudentQ1 => '¿Cómo encontrar un tutor?';

  @override
  String get faqStudentA1 =>
      'Utilice la barra de búsqueda para encontrar tutores disponibles según la materia o tema que necesites.';

  @override
  String get faqStudentQ2 => '¿Cómo reservo una sesión?';

  @override
  String get faqStudentA2 =>
      'Una vez que encuentres un tutor, consulta su perfil y selecciona un horario disponible que te convenga. Haz clic en \"Reservar” y sigue las instrucciones para confirmar tu sesión.';

  @override
  String get faqStudentQ3 => '¿Qué pasa si necesito cancelar o reprogramar?';

  @override
  String get faqStudentA3 =>
      'Las tutorías no pueden cancelarse una vez reservadas. Si ocurrió algún inconveniente, contáctanos y con gusto te ayudaremos.';

  @override
  String get faqStudentQ4 => '¿Cómo pago las sesiones?';

  @override
  String get faqStudentA4 =>
      'Los pagos se realizan a través del QR proporcionado en tu reserva o también por transferencia bancaria con los datos que se muestran en pantalla.';

  @override
  String get faqStudentQ5 => '¿Qué debo hacer si mi tutor no se presenta?';

  @override
  String get faqStudentA5 =>
      'Si tu tutor no se presenta a una sesión programada, comunícate con soporte de inmediato para obtener ayuda y agendar una reprogramación o un reembolso.';

  @override
  String get faqStudentQ6 => '¿Cómo puedo dejar comentarios?';

  @override
  String get faqStudentA6 =>
      'Entra al perfil del tutor, desliza hacia abajo y dirígete a la sección de reseñas, donde podrás ver las calificaciones y comentarios de los estudiantes.';

  @override
  String get faqTutorQ1 => '¿Cómo puedo ser tutor?';

  @override
  String get faqTutorA1 =>
      'Crea una cuenta, rellena el formulario y al final selecciona \"Tutor\". Crea tu perfil y envía la documentación necesaria para su aprobación.';

  @override
  String get faqTutorQ2 => '¿Qué cualificaciones necesito para ser tutor?';

  @override
  String get faqTutorA2 =>
      'No es requisito tener titulación académica. Si quieres enseñar \"algo\" puedes hacerlo.';

  @override
  String get faqTutorQ3 => '¿Cómo configuro mi disponibilidad?';

  @override
  String get faqTutorA3 =>
      'Inicia sesión en tu cuenta, accede a la sección “Administrar tiempo disponible” y actualiza tu calendario con tus franjas horarias disponibles.';

  @override
  String get faqTutorQ4 => '¿Qué debo hacer si un estudiante cancela?';

  @override
  String get faqTutorA4 =>
      'Los estudiantes no tienen la opción de cancelar una sesión después de reservarla. Si el alumno te informa de algún problema, recomiéndale escribir a nuestro contacto para recibir ayuda.';

  @override
  String get professionNotAvailable => 'Profesión no disponible';

  @override
  String get search => 'Buscar';

  @override
  String get bookings => 'Reservas';

  @override
  String get history => 'Historial';

  @override
  String tutorsFoundForTutor(int count, String tutorName) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tutores encontrados para $tutorName',
      one: '$count tutor encontrado para $tutorName',
      zero: 'No se encontraron tutores para $tutorName',
    );
    return '$_temp0';
  }

  @override
  String tutorsFoundForKeyword(int count, String keyword) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tutores encontrados para $keyword',
      one: '$count tutor encontrado para $keyword',
      zero: 'No se encontraron tutores para $keyword',
    );
    return '$_temp0';
  }

  @override
  String get studentReviewsTitle => 'Reseñas de Estudiantes';

  @override
  String resultsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count resultados encontrados',
      one: '$count resultado encontrado',
      zero: 'No se encontraron resultados',
    );
    return '$_temp0';
  }

  @override
  String get noReviewsAvailable => 'No hay reseñas disponibles';

  @override
  String get defaultStudentName => 'Estudiante';

  @override
  String get defaultGuestEmail => 'email@ejemplo.com';

  @override
  String get emailCannotBeEmpty => 'El correo no puede estar vacío';

  @override
  String get enterValidEmail => 'Ingresa un correo válido';

  @override
  String get passwordCannotBeEmpty => 'La contraseña no puede estar vacía';

  @override
  String get passwordMinLength =>
      'La contraseña debe tener al menos 6 caracteres';

  @override
  String get loginSuccessful => 'Inicio de sesión exitoso';

  @override
  String get emailNotVerified =>
      'Tu correo no está verificado. Revisa tu bandeja y confirma tu cuenta.';

  @override
  String get serverNotAvailable =>
      'El servidor no está disponible. Intenta nuevamente más tarde.';

  @override
  String get serverDownTitle => 'Servidor temporalmente fuera de servicio';

  @override
  String get serverDownMessage =>
      'El servidor no está disponible en este momento. Por favor intenta de nuevo más tarde.';

  @override
  String get ok => 'OK';

  @override
  String get loginFailed =>
      'No se pudo iniciar sesión. Revisa tus datos e inténtalo de nuevo.';

  @override
  String get resendEmailSuccess =>
      'Hemos reenviado el correo. Revisa tu bandeja de entrada para verificar tu cuenta.';

  @override
  String get resendEmailFailed =>
      'No se pudo reenviar el correo. Intenta de nuevo más tarde.';

  @override
  String get noActiveSession => 'Error: No hay sesión activa';

  @override
  String get emailVerificationTitle => 'Verificación de correo';

  @override
  String get resendEmailButton => 'Volver a enviar correo';

  @override
  String get googleTokenError => 'No se pudo obtener el token de Google';

  @override
  String get googleLoginError => 'Error al iniciar sesión con Google';

  @override
  String get homeButton => 'INICIO';

  @override
  String get loginScreenTitle => 'Inicia sesión en tu cuenta';

  @override
  String get loginScreenSubtitle =>
      'Accede a cursos, administra tu agenda,\ny mantente conectado.';

  @override
  String get emailHint => 'Correo electrónico';

  @override
  String get passwordHint => 'Contraseña';

  @override
  String get rememberAccount => 'Recordar cuenta en dispositivo';

  @override
  String get loginButton => 'Ingresar';

  @override
  String get loginWithGoogle => 'Iniciar sesión con Google';

  @override
  String get forgotPassword => '¿Olvidaste tu contraseña?';

  @override
  String get noAccountRegister => '¿No tienes una cuenta?, Regístrate';

  @override
  String get defaultTutorName => 'Tutor';

  @override
  String get defaultSubjectName => 'Tutoría';

  @override
  String get defaultPendingStatus => 'pendiente';

  @override
  String get onboardingBannerTitle => '¡Estás a un paso de enseñar!';

  @override
  String get onboardingBannerSubtitle =>
      'Tu perfil está incompleto. Configúralo ahora para empezar a recibir estudiantes.';

  @override
  String get onboardingBannerButton => 'Completar mi perfil ahora';

  @override
  String get quickAccessTitle => 'Accesos Rápidos';

  @override
  String get mySchedule => 'Mi Agenda';

  @override
  String get mySubjects => 'Mis Materias';

  @override
  String get viewProfile => 'Ver Perfil';

  @override
  String get todaysClasses => 'Clases de hoy';

  @override
  String get viewSchedule => 'Ver Agenda';

  @override
  String get noDate => 'SIN FECHA';

  @override
  String get statusPending => 'Pendiente';

  @override
  String get statusAccepted => 'Aceptado';

  @override
  String get statusInProgress => 'En curso';

  @override
  String get statusCompleted => 'Completado';

  @override
  String get meetLinkNotAvailable =>
      'El enlace de Meet aún no está disponible.';

  @override
  String get meetingLinkLabel => 'Enlace de reunión';

  @override
  String get meetButton => 'Meet';

  @override
  String get linkCopied => 'Enlace copiado';

  @override
  String get meetingStartedWaitingLink =>
      'Reunión iniciada, esperando enlace...';

  @override
  String get enterSession => 'Entrar';

  @override
  String get startSession => 'Iniciar';

  @override
  String get details => 'Detalles';

  @override
  String get allClear => '¡Todo despejado!';

  @override
  String get offlineMode => 'Modo offline';

  @override
  String get noClassesToday => 'No tienes clases programadas para hoy.';

  @override
  String get noUpcomingClasses => 'No tienes clases próximas por ahora.';

  @override
  String get activateAvailability =>
      'Activa tu disponibilidad para que los alumnos te vean.';

  @override
  String get termsAcceptedSuccessfully => '¡Términos aceptados correctamente!';

  @override
  String get errorAcceptingTerms =>
      'Error al aceptar los términos. Intenta nuevamente.';

  @override
  String get couldNotOpenLink => 'No se pudo abrir el enlace';

  @override
  String get tutoriaReady => '¡TUTORÍA LISTA!';

  @override
  String get tutoriaReadySubtitle =>
      'El pago fue confirmado. ¡Entra a la clase ahora!';

  @override
  String get fuisteElegido => '¡FUISTE ELEGIDO!';

  @override
  String get fuisteElegidoSubtitle =>
      'El estudiante está pagando. Toca para ver detalles.';

  @override
  String get solicitudTomada => 'SOLICITUD YA TOMADA';

  @override
  String get solicitudTomadaSubtitle =>
      'Esta tutoría ya ha sido asignada a otro profesor';

  @override
  String get solicitudExpirada => 'SOLICITUD EXPIRADA';

  @override
  String get solicitudExpiradaSubtitle =>
      'Esta invitación ya no está disponible';

  @override
  String get nuevaSolicitud => '¡NUEVA SOLICITUD!';

  @override
  String get nuevaSolicitudSubtitle => 'Un estudiante necesita tu ayuda ahora';

  @override
  String get unirseAlasClase => 'Unirse a la Clase';

  @override
  String get verEstadoPago => 'Ver Estado de Pago';

  @override
  String get revisarSolicitud => 'Revisar Solicitud';

  @override
  String greeting(String name) {
    return 'Hola, $name';
  }

  @override
  String get verified => 'VERIFICADO';

  @override
  String get unverified => 'SIN VERIFICAR';

  @override
  String get agendaTitle => 'AGENDA';

  @override
  String get myClasses => 'MIS CLASES';

  @override
  String get availability => 'DISPONIBILIDAD';

  @override
  String get myNextClasses => 'Próximas Reservas';

  @override
  String get configureSchedule => 'CONFIGURAR HORARIOS';

  @override
  String selectedDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días seleccionados',
      one: '$count día seleccionado',
    );
    return '$_temp0';
  }

  @override
  String get scheduleAddedSuccessfully => 'Horario agregado exitosamente';

  @override
  String get errorSavingSchedule => 'Error al guardar el horario';

  @override
  String get freeDay => 'DÍA LIBRE';

  @override
  String get noClassesTodayMessage =>
      'No tienes clases programadas para hoy.\n¡Aprovecha para descansar!';

  @override
  String daysSelected(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días seleccionados',
      one: '1 día seleccionado',
    );
    return '$_temp0';
  }

  @override
  String get subjectsTitle => 'Materias';

  @override
  String get subjectsManagement => 'GESTIÓN DE MATERIAS';

  @override
  String youHaveSubjects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count materias',
      one: '$count materia',
    );
    return 'Tienes $_temp0';
  }

  @override
  String get noSubjectsYet => 'No tienes materias agregadas aún.';

  @override
  String get noSearchResults => 'No se encontraron resultados.';

  @override
  String get subjectAlreadyAdded => 'Ya tienes esta materia';

  @override
  String subjectAddedSuccess(String name) {
    return 'La materia \"$name\" fue añadida correctamente.';
  }

  @override
  String subjectAddedError(String name) {
    return 'No se pudo añadir \"$name\". Intenta de nuevo.';
  }

  @override
  String subjectDeletedSuccess(String name) {
    return 'Materia \'$name\' eliminada correctamente.';
  }

  @override
  String subjectDeleteError(String name) {
    return 'Error al eliminar \'$name\'. Intenta de nuevo.';
  }

  @override
  String get profileTitle => 'MI PERFIL';

  @override
  String get videoProfile => 'VIDEO';

  @override
  String get legalSection => 'LEGAL';

  @override
  String get mustAcceptTerms => 'Debes aceptar los términos y condiciones';

  @override
  String get youMustAcceptTerms =>
      'Debes aceptar los términos y condiciones para continuar';

  @override
  String get logoutTitle => 'CERRAR SESIÓN';

  @override
  String get logoutConfirmMessage =>
      '¿Estás seguro de que deseas salir de tu cuenta de Tutor?';

  @override
  String get logoutButton => 'Salir';

  @override
  String get cancelButton => 'Cancelar';

  @override
  String get logoutSuccess => 'Sesión cerrada correctamente.';

  @override
  String get configureQR => 'Configurar Código QR';

  @override
  String get speedUpPayments => 'Agiliza tus pagos';

  @override
  String get qrDescription =>
      'Sube tu código QR bancario recibir tus pagos de forma rápida y segura.';

  @override
  String get noQRCode => 'Sin código QR';

  @override
  String get changeQRCode => 'Cambiar Código QR';

  @override
  String get deleteQRCode => 'Eliminar Código QR';

  @override
  String get uploadQRCode => 'Subir Código QR';

  @override
  String get deleteQRConfirmTitle => '¿Eliminar QR?';

  @override
  String get deleteQRConfirmMessage =>
      'Si eliminas tu QR, los estudiantes no podrán realizarte pagos directos hasta que subas uno nuevo.';

  @override
  String get deleteButton => 'Eliminar';

  @override
  String get qrUploadedSuccessfully => '¡QR subido exitosamente!';

  @override
  String get qrDeletedSuccessfully => 'QR eliminado correctamente';

  @override
  String get errorUploadingQR => 'Error al seleccionar imagen';

  @override
  String get errorSelectingImage => 'Error al seleccionar imagen';

  @override
  String get errorLoadingQR => 'Error al cargar';

  @override
  String get closeQRViewer => 'Cerrar QR';

  @override
  String get searchByTutorHint => 'Busca por tutor...';

  @override
  String get searchBySubjectHint => 'Busca por materia...';

  @override
  String get all => 'Todos';

  @override
  String get available => 'Disponible';

  @override
  String get topRated => 'Mejor Valorado';

  @override
  String get price => 'Precio';

  @override
  String reviewsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reseñas',
      one: '1 reseña',
      zero: '0 reseñas',
    );
    return '$_temp0';
  }

  @override
  String get start => 'Inicio';

  @override
  String get schedule => 'Agendar';

  @override
  String get pressBackAgainToExit =>
      'Presiona el botón de retroceso de nuevo para salir';

  @override
  String get subjectsTabTitle => 'Materias';

  @override
  String get subjectsTabSubtitle =>
      'Aquí verás todas las materias que estás estudiando';

  @override
  String get homeNavigation => 'INICIO';

  @override
  String get scheduleNavigation => 'AGENDA';

  @override
  String get subjectsNavigation => 'MATERIAS';

  @override
  String get profileNavigation => 'PERFIL';

  @override
  String get dayLabel => 'DÍA';

  @override
  String get monthLabel => 'MES';

  @override
  String get withoutScheduleToday => 'SIN HORARIOS HOY';

  @override
  String get withoutScheduleThisMonth => 'SIN HORARIOS ESTE MES';

  @override
  String get workingHours => 'Horario de Trabajo';

  @override
  String get defineRangeSelectedDays =>
      'Define el rango para los días seleccionados';

  @override
  String get startTime => 'INICIA';

  @override
  String get endTime => 'FINALIZA';

  @override
  String get confirmSchedule => 'CONFIRMAR HORARIO';

  @override
  String get scheduleConfiguredSuccessfully =>
      'Horario de trabajo configurado correctamente';

  @override
  String get couldNotSaveSchedule =>
      'No se pudo guardar el horario. Inténtalo de nuevo.';

  @override
  String get scheduleDeletedSuccessfully => 'Horario eliminado correctamente';

  @override
  String get errorDeletingSchedule =>
      'Error al eliminar el horario. Verifica tu conexión.';

  @override
  String get endTimeGreaterThanStart =>
      'La hora de fin debe ser mayor a la de inicio';

  @override
  String get addSchedule => 'AÑADIR';

  @override
  String get hourlySchedule => 'HORARIO';

  @override
  String get calendarLabel => 'CALENDARIO';

  @override
  String get rangeMode => 'MODO RANGO';

  @override
  String get rangeActive => 'RANGO ACTIVO';

  @override
  String get multipleSelection => 'SELECCIÓN MÚLTIPLE';

  @override
  String get dayActive => 'DÍA ACTIVO';

  @override
  String get acceptButton => 'ACEPTAR';

  @override
  String get configureSchedulesButton => 'CONFIGURAR HORARIOS';

  @override
  String get cancelModal => 'CANCELAR';

  @override
  String get selectRange => 'SELECCIONA UN RANGO';

  @override
  String get selectedDaysLabel => 'DÍAS SELECCIONADOS';

  @override
  String get dayBlocksLabel => 'BLOQUES DEL DÍA';

  @override
  String get clearSelection => 'LIMPIAR';

  @override
  String get noBlocksRegistered => 'SIN BLOQUES REGISTRADOS';

  @override
  String get readyToConfigureSchedules => 'LISTO PARA CONFIGURAR HORARIOS';

  @override
  String get deleteScheduleTitle => 'Eliminar horario';

  @override
  String get deleteScheduleConfirm =>
      '¿Estás seguro de que quieres eliminar este horario?';

  @override
  String get cancelDialogButton => 'Cancelar';

  @override
  String get deleteButton2 => 'Eliminar';

  @override
  String get scheduleDeletedSuccessfully2 => 'Horario eliminado exitosamente';

  @override
  String get errorDeletingScheduleMsg => 'Error al eliminar el horario';

  @override
  String get sessionDuration => 'SESIÓN DE 20 MIN';

  @override
  String get configureSchedulesCount => 'CONFIGURAR HORARIOS';

  @override
  String get previousDay => 'Día anterior';

  @override
  String get nextDay => 'Próximo día';

  @override
  String get instantTutoring => 'Tutorías al instante,';

  @override
  String get multiplyYourClasses => 'multiplica tus clases';

  @override
  String get receiveTutoringRequests =>
      'Recibe solicitudes de estudiantes en tiempo real. Acepta los términos regulatorios para habilitar tus alertas push y empezar a enseñar al instante.';

  @override
  String get iHaveReadAndAccept => 'He leído y acepto los ';

  @override
  String get acceptAndContinue => 'ACEPTAR Y CONTINUAR';

  @override
  String get withStudent => 'con';

  @override
  String get deleteSubject => 'Eliminar materia';

  @override
  String get deleteSubjectConfirm =>
      '¿Estás seguro de que quieres eliminar esta materia?';

  @override
  String get subjectDeletedSuccessfully => 'Materia eliminada exitosamente';

  @override
  String get errorDeletingSubject => 'Error al eliminar la materia';

  @override
  String get enterEmail => 'Ingresa tu correo';

  @override
  String get invalidEmail => 'Ingresa un correo válido';

  @override
  String get invalidName => 'Solo se permiten letras, espacios y guiones';

  @override
  String get invalidCellphone =>
      'Ingresa un celular válido (solo números, de 7 a 15 dígitos)';

  @override
  String get invalidPrice => 'Ingresa un monto válido entre 0 y 999999.99';

  @override
  String get sendResetLink => 'Enviar enlace de restablecimiento';

  @override
  String get resetPassword => 'Restablecer contraseña';

  @override
  String get enterEmailToReset =>
      'Ingresa tu correo para restablecer la contraseña de tu cuenta.';

  @override
  String get verifyEmail => '¡Verifica tu correo!';

  @override
  String get verificationEmailSent =>
      'Te hemos enviado un correo de verificación a:';

  @override
  String get resendVerificationEmail => 'Reenviar correo de verificación';

  @override
  String get checkInboxAndClick =>
      'Revisa tu bandeja de entrada y haz clic en el enlace para activar tu cuenta.';

  @override
  String get backToRegistration => 'Volver al registro';

  @override
  String get enterFirstName => 'Ingresa tu nombre';

  @override
  String get enterLastName => 'Ingresa tus apellidos';

  @override
  String get enterPhoneNumber => 'Ingresa tu número de celular';

  @override
  String get invalidPhoneNumber => 'Ingresa un número válido';

  @override
  String get enterPassword => 'Ingresa una contraseña';

  @override
  String get passwordMinChars => 'Usa al menos 8 caracteres';

  @override
  String get passwordsDontMatch => 'Las contraseñas deben coincidir';

  @override
  String get acceptTermsAndPrivacy =>
      'Acepta términos y privacidad para continuar';

  @override
  String get successfulRegistration => 'Registro exitoso, verifica tu correo';

  @override
  String get failedToRegister => 'No se pudo registrar';

  @override
  String get secureConnectionError =>
      'Error de conexión segura. Verifica tu conexión a internet.';

  @override
  String get serverConnectionError =>
      'No se pudo conectar al servidor. Verifica tu conexión a internet.';

  @override
  String get home_nav => 'INICIO';

  @override
  String get schedule_nav => 'AGENDA';

  @override
  String get favorites_nav => 'FAVORITO';

  @override
  String get profile_nav => 'PERFIL';

  @override
  String get loadingVideo => 'Cargando video...';

  @override
  String get thisMayTakeFewSeconds => 'Esto puede tomar unos segundos';

  @override
  String get clearCache => 'Limpiar Caché';

  @override
  String get profileUpdatedSuccessfully => 'Perfil actualizado exitosamente';

  @override
  String get errorUpdatingProfile => 'Error al actualizar el perfil';

  @override
  String get invoices => 'Facturas';

  @override
  String get noInvoices => 'Sin facturas';

  @override
  String get couldNotGetUserToken => 'No se pudo obtener el token de usuario.';

  @override
  String get errorResendingEmail => 'Error al reenviar el correo';

  @override
  String get time => 'Tiempo';

  @override
  String get viewFullDetails => 'Ver detalles completos';

  @override
  String get joinSession => 'Unirse a la sesión';

  @override
  String get confirmPasswordPrompt => 'Confirmar contraseña';

  @override
  String get registerWithGoogle => 'Registrarse con Google';

  @override
  String get createYourAccount => 'Crea tu cuenta';

  @override
  String get registerAsStudentOrTutor =>
      'Regístrate como estudiante o tutor y comienza tu viaje educativo con nosotros.';

  @override
  String get signUpWithGoogle => 'Registrarse con Google';

  @override
  String get authGoogleSelectRole =>
      'Selecciona cómo deseas registrarte en ClassGo';

  @override
  String get iHaveReadAndAgreeToAll =>
      'He leído y estoy de acuerdo con todos los ';

  @override
  String get andWord => 'y ';

  @override
  String get privacyPolicy => 'Políticas de Privacidad';

  @override
  String get alreadyHaveAnAccount => '¿Ya tienes una cuenta? ';

  @override
  String get signIn => 'Iniciar sesión';

  @override
  String get successfulUserRegistration => 'Registro de usuarios exitoso';

  @override
  String get couldNotObtainGoogleToken =>
      'No se pudo obtener el token de Google';

  @override
  String get errorRegisteringWithGoogle => 'Error al registrarse con Google';

  @override
  String get registrationSuccess => 'Registro exitoso, verifica tu correo';

  @override
  String get home => 'Inicio';

  @override
  String get phoneNumber => 'Número de celular';

  @override
  String get nombres => 'Nombres';

  @override
  String get apellidos => 'Apellidos';

  @override
  String get calendar => 'CALENDARIO';

  @override
  String get filterSubjects => 'Filtrar materias...';

  @override
  String get selectInstitutionType => 'Selecciona tipo de institución';

  @override
  String get selectSubject => 'Selecciona una materia';

  @override
  String selectedDate(String date) {
    return 'Fecha Seleccionada: $date';
  }

  @override
  String get noSubjects => 'No hay materias';

  @override
  String get createNewReservationModal => 'Crear nueva reserva';

  @override
  String get selectInstitutionTypeHint => 'Selecciona tipo de institución';

  @override
  String get selectMatterHint => 'Selecciona una materia';

  @override
  String get withoutTime => 'Sin hora';

  @override
  String get reservationDetails => 'Detalle de la reserva';

  @override
  String get id => 'ID';

  @override
  String get end => 'Fin';

  @override
  String get status => 'Estado';

  @override
  String get meet => 'Meet';

  @override
  String get close => 'Cerrar';

  @override
  String get loadingReservations => 'Cargando reservas...';

  @override
  String reservationCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reservas',
      one: '1 reserva',
    );
    return '$_temp0';
  }

  @override
  String get noReservationsForThisDay => 'No hay reservas para este día';

  @override
  String get whatSubjectNeedHelp => '¿En qué materia\nte ayudamos hoy?';

  @override
  String get searchSubjectPlaceholder => 'Ej. Matemáticas, Inglés...';

  @override
  String get exploreCategoriesTitle => 'Explorar Categorías';

  @override
  String get confirmSearch => 'Confirmar Búsqueda';

  @override
  String confirmSearchMessage(String subject) {
    return '¿Deseas buscar un tutor disponible ahora mismo para la materia de $subject?';
  }

  @override
  String get yesSearchTutor => 'Sí, Buscar Tutor';

  @override
  String searchResults(int count) {
    return 'Resultados ($count)';
  }

  @override
  String get noSubjectsFound => 'No se encontraron materias.';

  @override
  String get connectionError => 'Error de conexión.';

  @override
  String get activeTutoring => 'Tutoría Activa';

  @override
  String get primary => 'Primaria';

  @override
  String get secondary => 'Secundaria';

  @override
  String get exactSciences => 'Ciencias Exactas';

  @override
  String get advancedEngineering => 'Ingeniería Avanzada';

  @override
  String get socialAndEconomicSciences => 'Ciencias Sociales y Económicas';

  @override
  String get languages => 'Idiomas';

  @override
  String get marketingAndDigitalCommunication =>
      'Marketing y Comunicación Digital';

  @override
  String get artAndDesign => 'Arte y Diseño';

  @override
  String get gastronomyAndPastry => 'Gastronomía y Repostería';

  @override
  String get engineeringAndTechnology => 'Ingeniería y Tecnología';

  @override
  String get psychologyAndPersonalDevelopment =>
      'Psicología y Desarrollo Personal';

  @override
  String get sportsAndWellness => 'Deporte y Bienestar';

  @override
  String get searchingForTutors => 'Buscando tutores...';

  @override
  String get timeoutMessage => 'El tiempo terminó. Ningún tutor disponible.';

  @override
  String get resumingActiveTutoring => 'Retomando tu tutoría activa';

  @override
  String get tutorsReady => 'Tutores Listos';

  @override
  String tutorsResponded(String subject) {
    return 'Han respondido a tu solicitud de $subject.';
  }

  @override
  String get confirmingTutor => 'Confirmando tutor...';

  @override
  String get newRequest => 'Nueva solicitud';

  @override
  String get myVideo => 'Mi Video';

  @override
  String get closeButton => 'Cerrar';

  @override
  String get videoLoadError => 'No se pudo cargar el video';

  @override
  String get agendaSegment => 'Agenda';

  @override
  String get materialSupport => 'Material de apoyo';

  @override
  String get attachMaterial => 'Adjuntar material';

  @override
  String get downloadOrShare => 'Descargar';

  @override
  String get deleteMaterial => 'Eliminar';

  @override
  String get editMaterial => 'Editar';

  @override
  String get noAttachedMaterial => 'Sin material adjuntado.';

  @override
  String get noTutoringMaterial =>
      'Selecciona una tutoría para ver sus materiales.';

  @override
  String get attachFile => 'Adjuntar archivo';

  @override
  String get selectFile => 'Seleccionar archivo';

  @override
  String get materialDescriptionLabel => '¿De qué trata este material?';

  @override
  String get materialDescriptionPlaceholder =>
      'Ejemplo: ejercicios de práctica que me cuestan resolver...';

  @override
  String get attachmentsForSession => 'Archivos adjuntos para esta sesión';

  @override
  String get tutoringDetails => 'Detalles de la tutoría';

  @override
  String get timeConnector => 'a';

  @override
  String get materialOptionalNote => 'Adjuntar material de apoyo es opcional.';

  @override
  String get savedStatus => 'Guardado';

  @override
  String get statusNotCompleted => 'No completado';

  @override
  String get statusRejected => 'Rechazado';

  @override
  String get statusCancelled => 'Cancelado';

  @override
  String get noMaterialsAttached => 'Sin materiales adjuntos';

  @override
  String materialsAttached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count materiales adjuntos',
      one: '$count material adjunto',
    );
    return '$_temp0';
  }

  @override
  String get tapCardToSeeDetails =>
      'Toca la tarjeta para ver detalles o agregar archivos.';

  @override
  String get tutorLabel => 'Tutor: ';

  @override
  String get studentLabel => 'Estudiante: ';

  @override
  String get maxSize5Mb => 'PDF, DOCX, XLSX, JPG, PNG (Máx. 5 MB)';

  @override
  String get save => 'Guardar';

  @override
  String get fileNotAllowed => 'Este tipo de archivo no está permitido.';

  @override
  String get fileTooLarge => 'El archivo supera el límite de 5 MB.';

  @override
  String get descriptionRequired => 'Por favor escribe una breve descripción.';

  @override
  String get descriptionMinLength =>
      'La descripción debe tener al menos 2 caracteres.';

  @override
  String get descriptionMaxLength =>
      'La descripción no debe superar los 500 caracteres.';

  @override
  String get deleteMaterialConfirm => '¿Eliminar este material?';

  @override
  String get deleteMaterialDescription => 'Esta acción no se puede deshacer.';

  @override
  String get editMaterialDescription =>
      'Actualiza la descripción o reemplaza el archivo.';

  @override
  String get materialDeleted => 'Material eliminado.';

  @override
  String get materialSaved => 'Material guardado.';

  @override
  String get loadingMaterials => 'Cargando materiales...';

  @override
  String get sharingFile => 'Descargando archivo...';

  @override
  String get downloadedFile => 'Archivo descargado';

  @override
  String get alreadyDownloaded => 'Archivo ya descargado';

  @override
  String get downloadingFile => 'Descargando archivo...';

  @override
  String get noAppToOpenFile => 'No hay una aplicación para abrir este archivo';

  @override
  String get noMaterialSelected =>
      'Arrastra un archivo o haz clic aquí para seleccionarlo';

  @override
  String get learnInFiveSteps =>
      'Aprende a usar Tutoría al Instante en 5 pasos';

  @override
  String get discoverHowToConnect =>
      'Descubre cómo conectarte con tutores en minutos';

  @override
  String get step1TapInstant => '1. Toca en \'Tutoría al Instante\'';

  @override
  String get findInstantTutoringButton =>
      'Inicia tu búsqueda rápida presionando botón de tutoría al instante';

  @override
  String get step2ChooseSubject => '2. Elige tu materia';

  @override
  String get selectYourFavoriteSubject =>
      'Selecciona la materia en la que necesitas ayuda';

  @override
  String get step3ConnectTutor => '3. Elige a tu tutor';

  @override
  String get browseTutorsAndConnect =>
      'Revisa los tutores disponibles y elige el que más te guste';

  @override
  String get step4ResolveDougbts => '4. Sube tu comprobante';

  @override
  String get getInstantAnswers =>
      'Adjunta la captura de tu pago y confirma la transacción';

  @override
  String get step5Confirmation => '5. ¡Resuelve tus dudas!';

  @override
  String get receiveConfirmation =>
      'Recibe tu confirmación y presiona \'Ir a la clase\' para empezar en unos minutos';

  @override
  String get startNow => '¡Comenzar Ahora!';

  @override
  String get signInToBegin =>
      'Inicia sesión para comenzar tu experiencia de aprendizaje';
}
