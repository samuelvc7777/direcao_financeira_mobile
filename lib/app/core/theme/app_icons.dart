import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Tamanhos padrão de ícone inspirados no Uber Base.
abstract final class AppIconSize {
  static const double xs = 14;
  static const double sm = 16;
  static const double md = 20;
  static const double lg = 24;
  static const double xl = 28;
  static const double xxl = 36;
}

/// Widget de ícone padronizado no estilo Uber Base (sharp, peso firme e preenchimento sólido por padrão).
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.icon, {
    super.key,
    this.size = AppIconSize.md,
    this.color,
    this.filled = true,
    this.weight = 500,
    this.semanticLabel,
  });

  final IconData icon;
  final double size;
  final Color? color;
  final bool filled;
  final double weight;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Icon(
      icon,
      size: size,
      color: color,
      fill: filled ? 1 : 0,
      weight: weight,
      grade: 0,
      opticalSize: size,
      semanticLabel: semanticLabel,
    );
  }
}

/// Catálogo único de ícones do app usando `Material Symbols Sharp`
/// (Apache 2.0) para estética geométrica de alto contraste estilo Uber Base.
///
/// Nenhum arquivo fora deste módulo deve referenciar `Icons.*` ou `Symbols.*`.
abstract final class AppIcons {
  // Navegação e estrutura
  static const IconData home = Symbols.home_sharp;
  static const IconData homeOutlined = Symbols.home_sharp;
  static const IconData transactions = Symbols.receipt_long_sharp;
  static const IconData journey = Symbols.work_history_sharp;
  static const IconData settings = Symbols.settings_sharp;
  static const IconData dashboard = Symbols.dashboard_sharp;
  static const IconData dashboardCustomize = Symbols.dashboard_customize_sharp;
  static const IconData apps = Symbols.apps_sharp;
  static const IconData gridView = Symbols.grid_view_sharp;
  static const IconData menuViewWeek = Symbols.view_week_sharp;
  static const IconData openInNew = Symbols.open_in_new_sharp;
  static const IconData fullscreen = Symbols.fullscreen_sharp;

  // Setas e controles
  static const IconData arrowBack = Symbols.arrow_back_sharp;
  static const IconData arrowBackIos = Symbols.arrow_back_ios_new_sharp;
  static const IconData arrowForward = Symbols.arrow_forward_sharp;
  static const IconData arrowUp = Symbols.arrow_upward_sharp;
  static const IconData arrowDown = Symbols.arrow_downward_sharp;
  static const IconData chevronLeft = Symbols.chevron_left_sharp;
  static const IconData chevronRight = Symbols.chevron_right_sharp;
  static const IconData expandMore = Symbols.expand_more_sharp;
  static const IconData keyboardArrowDown = Symbols.keyboard_arrow_down_sharp;
  static const IconData unfoldMore = Symbols.unfold_more_sharp;
  static const IconData swapHoriz = Symbols.swap_horiz_sharp;
  static const IconData syncAlt = Symbols.sync_alt_sharp;
  static const IconData alignLeft = Symbols.align_horizontal_left_sharp;
  static const IconData alignRight = Symbols.align_horizontal_right_sharp;
  static const IconData alignTop = Symbols.vertical_align_top_sharp;
  static const IconData alignBottom = Symbols.vertical_align_bottom_sharp;

  // Ações comuns
  static const IconData add = Symbols.add_sharp;
  static const IconData addCircle = Symbols.add_circle_sharp;
  static const IconData remove = Symbols.remove_sharp;
  static const IconData removeCircle = Symbols.do_not_disturb_on_sharp;
  static const IconData edit = Symbols.edit_sharp;
  static const IconData editNote = Symbols.edit_note_sharp;
  static const IconData editCalendar = Symbols.edit_calendar_sharp;
  static const IconData delete = Symbols.delete_sharp;
  static const IconData save = Symbols.save_sharp;
  static const IconData close = Symbols.close_sharp;
  static const IconData check = Symbols.check_sharp;
  static const IconData checkCircle = Symbols.check_circle_sharp;
  static const IconData cancel = Symbols.cancel_sharp;
  static const IconData copy = Symbols.content_copy_sharp;
  static const IconData refresh = Symbols.refresh_sharp;
  static const IconData restart = Symbols.restart_alt_sharp;
  static const IconData sync = Symbols.sync_sharp;
  static const IconData syncProblem = Symbols.sync_problem_sharp;
  static const IconData cloudSync = Symbols.cloud_sync_sharp;
  static const IconData tune = Symbols.tune_sharp;
  static const IconData archive = Symbols.archive_sharp;
  static const IconData logout = Symbols.logout_sharp;
  static const IconData touchApp = Symbols.touch_app_sharp;
  static const IconData notes = Symbols.notes_sharp;
  static const IconData folder = Symbols.folder_sharp;
  static const IconData sell = Symbols.sell_sharp;
  static const IconData labelImportant = Symbols.label_important_sharp;
  static const IconData category = Symbols.category_sharp;

  // Finanças, bancos, cartões e metas
  static const IconData wallet = Symbols.account_balance_wallet_sharp;
  static const IconData walletAlt = Symbols.wallet_sharp;
  static const IconData bank = Symbols.account_balance_sharp;
  static const IconData creditCard = Symbols.credit_card_sharp;
  static const IconData creditCardOff = Symbols.credit_card_off_sharp;
  static const IconData money = Symbols.attach_money_sharp;
  static const IconData moneyOff = Symbols.money_off_sharp;
  static const IconData payments = Symbols.payments_sharp;
  static const IconData pix = Symbols.qr_code_2_sharp;
  static const IconData qrCode = Symbols.qr_code_sharp;
  static const IconData savings = Symbols.savings_sharp;
  static const IconData receipt = Symbols.receipt_long_sharp;
  static const IconData percent = Symbols.percent_sharp;
  static const IconData calculate = Symbols.calculate_sharp;
  static const IconData shoppingBag = Symbols.shopping_bag_sharp;
  static const IconData shoppingCart = Symbols.shopping_cart_sharp;
  static const IconData restaurant = Symbols.restaurant_sharp;
  static const IconData flag = Symbols.flag_sharp;
  static const IconData trophy = Symbols.emoji_events_sharp;
  static const IconData star = Symbols.star_sharp;
  static const IconData favorite = Symbols.favorite_sharp;
  static const IconData cardGiftcard = Symbols.card_giftcard_sharp;
  static const IconData ticket = Symbols.confirmation_number_sharp;
  static const IconData barChart = Symbols.bar_chart_sharp;
  static const IconData showChart = Symbols.show_chart_sharp;
  static const IconData waterfallChart = Symbols.waterfall_chart_sharp;
  static const IconData trendingUp = Symbols.trending_up_sharp;
  static const IconData trendingDown = Symbols.trending_down_sharp;
  static const IconData accountTree = Symbols.account_tree_sharp;

  // Mobilidade, jornada, mapa e manutenção
  static const IconData car = Symbols.directions_car_sharp;
  static const IconData carFilled = Symbols.directions_car_filled_sharp;
  static const IconData taxi = Symbols.local_taxi_sharp;
  static const IconData bus = Symbols.directions_bus_sharp;
  static const IconData motorcycle = Symbols.two_wheeler_sharp;
  static const IconData fuel = Symbols.local_gas_station_sharp;
  static const IconData route = Symbols.route_sharp;
  static const IconData altRoute = Symbols.alt_route_sharp;
  static const IconData addRoad = Symbols.add_road_sharp;
  static const IconData map = Symbols.map_sharp;
  static const IconData location = Symbols.location_on_sharp;
  static const IconData addLocation = Symbols.add_location_alt_sharp;
  static const IconData myLocation = Symbols.my_location_sharp;
  static const IconData pinDrop = Symbols.pin_drop_sharp;
  static const IconData personPinCircle = Symbols.person_pin_circle_sharp;
  static const IconData speed = Symbols.speed_sharp;
  static const IconData traffic = Symbols.traffic_sharp;
  static const IconData build = Symbols.build_sharp;
  static const IconData tireRepair = Symbols.tire_repair_sharp;
  static const IconData business = Symbols.business_sharp;
  static const IconData work = Symbols.work_sharp;
  static const IconData workHistory = Symbols.work_history_sharp;
  static const IconData homeWork = Symbols.home_work_sharp;
  static const IconData noTransfer = Symbols.no_transfer_sharp;
  static const IconData straighten = Symbols.straighten_sharp;
  static const IconData trackChanges = Symbols.track_changes_sharp;

  // Tempo e calendário
  static const IconData calendarMonth = Symbols.calendar_month_sharp;
  static const IconData calendarToday = Symbols.calendar_today_sharp;
  static const IconData calendarViewMonth = Symbols.calendar_view_month_sharp;
  static const IconData dateRange = Symbols.date_range_sharp;
  static const IconData today = Symbols.today_sharp;
  static const IconData event = Symbols.event_sharp;
  static const IconData eventAvailable = Symbols.event_available_sharp;
  static const IconData schedule = Symbols.schedule_sharp;
  static const IconData accessTime = Symbols.access_time_sharp;
  static const IconData history = Symbols.history_sharp;
  static const IconData timer = Symbols.timer_sharp;
  static const IconData timerOff = Symbols.timer_off_sharp;
  static const IconData timelapse = Symbols.timelapse_sharp;
  static const IconData hourglassEmpty = Symbols.hourglass_empty_sharp;
  static const IconData hourglassTop = Symbols.hourglass_top_sharp;
  static const IconData update = Symbols.update_sharp;

  // Conta, segurança e sistema
  static const IconData person = Symbols.person_sharp;
  static const IconData personAdd = Symbols.person_add_sharp;
  static const IconData groupAdd = Symbols.group_add_sharp;
  static const IconData mail = Symbols.mail_sharp;
  static const IconData phone = Symbols.phone_android_sharp;
  static const IconData lock = Symbols.lock_sharp;
  static const IconData lockReset = Symbols.lock_reset_sharp;
  static const IconData visibility = Symbols.visibility_sharp;
  static const IconData visibilityOff = Symbols.visibility_off_sharp;
  static const IconData shield = Symbols.shield_sharp;
  static const IconData shieldMoon = Symbols.shield_moon_sharp;
  static const IconData privacyTip = Symbols.privacy_tip_sharp;
  static const IconData healthAndSafety = Symbols.health_and_safety_sharp;
  static const IconData monitorHeart = Symbols.monitor_heart_sharp;
  static const IconData accessibility = Symbols.accessibility_new_sharp;
  static const IconData darkMode = Symbols.dark_mode_sharp;
  static const IconData palette = Symbols.palette_sharp;
  static const IconData notifications = Symbols.notifications_active_sharp;
  static const IconData notificationsOff = Symbols.notifications_off_sharp;
  static const IconData systemUpdate = Symbols.system_update_alt_sharp;
  static const IconData verified = Symbols.verified_sharp;
  static const IconData help = Symbols.help_sharp;
  static const IconData info = Symbols.info_sharp;
  static const IconData error = Symbols.error_sharp;
  static const IconData warning = Symbols.warning_sharp;
  static const IconData wifiOff = Symbols.wifi_off_sharp;
  static const IconData storage = Symbols.sd_storage_sharp;
  static const IconData school = Symbols.school_sharp;
  static const IconData chatBubble = Symbols.chat_bubble_sharp;
  static const IconData spark = Symbols.auto_awesome_sharp;

  // Mídia, câmera, gravação e OCR
  static const IconData play = Symbols.play_arrow_sharp;
  static const IconData playCircle = Symbols.play_circle_sharp;
  static const IconData playLesson = Symbols.play_lesson_sharp;
  static const IconData pause = Symbols.pause_sharp;
  static const IconData pauseCircle = Symbols.pause_circle_sharp;
  static const IconData stop = Symbols.stop_sharp;
  static const IconData videocam = Symbols.videocam_sharp;
  static const IconData videocamOff = Symbols.videocam_off_sharp;
  static const IconData videoLibrary = Symbols.video_library_sharp;
  static const IconData mic = Symbols.mic_sharp;
  static const IconData micOff = Symbols.mic_off_sharp;
  static const IconData cameraSwitch = Symbols.cameraswitch_sharp;
  static const IconData photoCameraBack = Symbols.photo_camera_back_sharp;
  static const IconData photoLibrary = Symbols.photo_library_sharp;
  static const IconData photo = Symbols.photo_sharp;
  static const IconData brokenImage = Symbols.broken_image_sharp;
  static const IconData imageSearch = Symbols.image_search_sharp;
  static const IconData burstMode = Symbols.burst_mode_sharp;
  static const IconData motionPhotos = Symbols.motion_photos_on_sharp;
  static const IconData documentScanner = Symbols.document_scanner_sharp;
  static const IconData highQuality = Symbols.high_quality_sharp;
  static const IconData aspectRatio = Symbols.aspect_ratio_sharp;
  static const IconData blurOn = Symbols.blur_on_sharp;
  static const IconData bubbleChart = Symbols.bubble_chart_sharp;
  static const IconData opacity = Symbols.opacity_sharp;
  static const IconData textFields = Symbols.text_fields_sharp;
  static const IconData layers = Symbols.layers_sharp;
  static const IconData layersClear = Symbols.layers_clear_sharp;

  // Formas e seletores
  static const IconData dot = Symbols.circle_sharp;
  static const IconData fiberRecord = Symbols.fiber_manual_record_sharp;
  static const IconData radioChecked = Symbols.radio_button_checked_sharp;
  static const IconData radioUnchecked = Symbols.radio_button_unchecked_sharp;

  /// Mapeia chaves vindas do banco/API para ícones do catálogo.
  static IconData fromCategoryKey(
    String? key, {
    String? label,
    bool isIncome = false,
  }) {
    final normalizedKey = (key ?? '').trim().toLowerCase();
    final normalizedLabel = (label ?? '').trim().toLowerCase();

    return switch (normalizedKey) {
      'directions_car' => car,
      'local_gas_station' => fuel,
      'restaurant' => restaurant,
      'build' => build,
      'shopping_cart' => shoppingCart,
      'shopping_bag' => shoppingBag,
      'payments' => payments,
      'credit_card' => creditCard,
      'account_balance' => bank,
      'savings' => savings,
      'flag' => flag,
      'category' => category,
      _ => switch (normalizedLabel) {
        'combustível' || 'combustivel' => fuel,
        'alimentação' || 'alimentacao' => restaurant,
        'manutenção' || 'manutencao' => build,
        'ganhos app' => car,
        _ => isIncome ? payments : arrowUp,
      },
    };
  }
}
