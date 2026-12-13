/// A default profile, not a benchmark score. Android owns the classification.
import '../themes/surfaces.dart' show GlassMode;
enum DeviceTier { low, medium, high }

enum PerformanceMode { auto, full, light }

class PerformanceSnapshot {
  const PerformanceSnapshot({
    this.sequence = -1,
    this.device = const {},
    this.thermal = const {},
    this.loaded = false,
    this.available = false,
  });

  factory PerformanceSnapshot.fromMap(Map<Object?, Object?> raw) {
    Map<String, Object?> section(Object? value) => value is Map
        ? {
            for (final entry in value.entries)
              if (entry.key is String) entry.key as String: entry.value,
          }
        : const {};
    return PerformanceSnapshot(
      sequence: (raw['sequence'] as num?)?.toInt() ?? 0,
      device: section(raw['device']),
      thermal: section(raw['thermal']),
      loaded: raw['device'] is Map,
      available: true,
    );
  }

  final int sequence;
  final Map<String, Object?> device;
  final Map<String, Object?> thermal;
  final bool loaded;
  final bool available;

  DeviceTier get tier => DeviceTier.values.asNameMap()[device['tier']] ?? DeviceTier.medium;
  bool get thermalLightweight => thermal['lightweight'] == true;

  Map<String, Object?> toMap() => {'available': available, 'loaded': loaded, 'device': device, 'thermal': thermal};
}

/// 屏幕刷新率(设置 → 性能)。有些系统把第三方 App 默认压在 60Hz;App 一旦声明
/// 自己管刷新率,系统就会把开关显示成「应用内设置」——所以这里必须真的给用户一个
/// 选择,包括「跟随系统」把决定权还回去。
enum RefreshRateMode {
  /// 前台只要还在动就用屏幕最高刷新率,停下来交回系统(省电档)。
  ///
  /// 实测:交回之后这台机器会掉到 60Hz,滚动时再切回 120Hz,一来一回那段就是
  /// 用户看到的「跑不满」。所以默认不是它。
  auto,

  /// 前台一直声明最高刷新率(默认)。停下来也是 120Hz。
  max,

  /// 不声明偏好,完全由系统的刷新率设置决定。
  system,
}

/// Null per-feature values mean "use the current profile". Defaults are never persisted.
class PerformancePrefs {
  const PerformancePrefs({
    this.mode = PerformanceMode.auto,
    this.blur,
    this.glassRim,
    this.animations,
    this.fluid,
    this.progressiveBlur,
    this.textShimmer,
    this.textScramble,
    this.dynamicToolbar,
    this.refreshRate = RefreshRateMode.max,
    this.frameCache = true,
    this.loaded = false,
  });

  final PerformanceMode mode;

  /// 是否启用玻璃/模糊。false = 三档里的「关闭」。
  final bool? blur;

  /// 是否画边缘光与细线。blur 为真且它为假时，是三档里的「模糊」档。
  final bool? glassRim;
  final bool? animations;

  /// 灵动动效(见 `AppMotion.fluid`)。
  final bool? fluid;

  /// 渐进边缘模糊(见 `AppMotion.progressiveBlur`)。
  final bool? progressiveBlur;

  /// 思考与执行状态文字扫光(见 `AppMotion.textShimmer`)。
  final bool? textShimmer;

  /// 标题与状态切换字符解码出场(见 `AppMotion.textScramble`,默认关闭)。
  final bool? textScramble;

  /// 弹出与展开工具栏弹簧动效(见 `AppMotion.dynamicToolbar`)。
  final bool? dynamicToolbar;
  final RefreshRateMode refreshRate;

  /// HarmonyOS's engine holds back one frame to smooth rate changes, at slightly more touch
  /// delay. A switch because the difference can only be judged on a device.
  final bool frameCache;
  final bool loaded;

  /// Whether any per-effect override is active instead of following the profile.
  bool get hasEffectOverrides =>
      blur != null ||
      glassRim != null ||
      animations != null ||
      fluid != null ||
      progressiveBlur != null ||
      textShimmer != null ||
      textScramble != null ||
      dynamicToolbar != null;

  PerformancePrefs copyWith({
    PerformanceMode? mode,
    bool? blur,
    bool? glassRim,
    bool? animations,
    bool? fluid,
    bool? progressiveBlur,
    bool? textShimmer,
    bool? textScramble,
    bool? dynamicToolbar,
    RefreshRateMode? refreshRate,
    bool? frameCache,
    bool? loaded,
    bool resetEffects = false,
  }) => PerformancePrefs(
    mode: mode ?? this.mode,
    blur: resetEffects ? null : blur ?? this.blur,
    glassRim: resetEffects ? null : glassRim ?? this.glassRim,
    animations: resetEffects ? null : animations ?? this.animations,
    fluid: resetEffects ? null : fluid ?? this.fluid,
    progressiveBlur: resetEffects ? null : progressiveBlur ?? this.progressiveBlur,
    textShimmer: resetEffects ? null : textShimmer ?? this.textShimmer,
    textScramble: resetEffects ? null : textScramble ?? this.textScramble,
    dynamicToolbar: resetEffects ? null : dynamicToolbar ?? this.dynamicToolbar,
    refreshRate: refreshRate ?? this.refreshRate,
    frameCache: frameCache ?? this.frameCache,
    loaded: loaded ?? this.loaded,
  );
}

class PerformanceDefaults {
  const PerformanceDefaults({
    required this.lightweight,
    required this.blur,
    required this.glassRim,
    required this.reduceMotion,
    required this.fluidMotion,
    this.progressiveBlur = false,
    this.textShimmer = false,
    this.textScramble = false,
    this.dynamicToolbar = false,
    required this.petEnabled,
    required this.autoStartLocal,
    required this.recommendRemote,
  });

  factory PerformanceDefaults.resolve(PerformanceSnapshot snapshot, PerformancePrefs prefs) {
    final light =
        snapshot.thermalLightweight ||
        switch (prefs.mode) {
          PerformanceMode.auto => snapshot.tier == DeviceTier.low,
          PerformanceMode.full => false,
          PerformanceMode.light => true,
        };
    // 玻璃默认是真模糊：只有用户手动选了「轻量」模式才关，不再跟着设备分级走。
    final blur = prefs.blur ?? (prefs.mode != PerformanceMode.light);
    final reduceMotion = !(prefs.animations ?? !light);
    return PerformanceDefaults(
      lightweight: light,
      blur: blur,
      glassRim: prefs.glassRim ?? true,
      reduceMotion: reduceMotion,
      fluidMotion: !reduceMotion && (prefs.fluid ?? !light),
      progressiveBlur: blur && !reduceMotion && (prefs.progressiveBlur ?? !light),
      textShimmer: !reduceMotion && (prefs.textShimmer ?? !light),
      textScramble: !reduceMotion && (prefs.textScramble ?? false),
      dynamicToolbar: !reduceMotion && (prefs.dynamicToolbar ?? !light),
      petEnabled: !light,
      autoStartLocal: !light,
      recommendRemote: light || snapshot.tier == DeviceTier.low,
    );
  }

  final bool lightweight;
  final bool blur;
  final bool reduceMotion;

  /// 玻璃三档：关闭 / 只模糊 / 完整玻璃。
  GlassMode get glassMode =>
      !blur ? GlassMode.none : (glassRim ? GlassMode.ultra : GlassMode.standard);

  /// 是否画边缘光与细线（三档里的「玻璃」档）。
  final bool glassRim;

  /// 灵动档:动效没关,且用户选了或当前档位默认开(低端机、发热时默认关)。
  final bool fluidMotion;

  /// 渐进边缘模糊:模糊与动效都未关时按档位或覆盖生效。
  final bool progressiveBlur;

  /// 思考与执行状态文字扫光。
  final bool textShimmer;

  /// 标题与状态切换字符解码出场(默认关闭,保留原效果)。
  final bool textScramble;

  /// 弹出与展开工具栏弹簧过渡。
  final bool dynamicToolbar;
  final bool petEnabled;
  final bool autoStartLocal;
  final bool recommendRemote;

  /// Reserved for 7b. No tier opts into extra background residency by default.
  bool get keepEngineInBackground => false;

  Map<String, Object?> toMap() => {
    'lightweight': lightweight,
    'blur': blur,
    'reduceMotion': reduceMotion,
    'fluidMotion': fluidMotion,
    'progressiveBlur': progressiveBlur,
    'textShimmer': textShimmer,
    'textScramble': textScramble,
    'dynamicToolbar': dynamicToolbar,
    'petEnabledDefault': petEnabled,
    'autoStartLocalDefault': autoStartLocal,
    'recommendRemote': recommendRemote,
    'keepEngineInBackgroundDefault': keepEngineInBackground,
  };
}
