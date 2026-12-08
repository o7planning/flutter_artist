part of '../../core.dart';

class TildeCriterionConfig {
  final String suffix;
  final String parentMatchSuffix;
  final DefaultSettingPolicy defaultSettingPolicy;
  final String? patchTildeCriterionName;

  late final String afterTildeSuffix;
  late final String parentMatchAfterTildeSuffix;

  TildeCriterionConfig({
    required this.suffix,
    String? parentMatchSuffix,
    this.defaultSettingPolicy = DefaultSettingPolicy.onInitialOnly,
    this.patchTildeCriterionName,
  }) : parentMatchSuffix = parentMatchSuffix ?? suffix {
    TildeSuffixObj tsObj = TildeSuffixObj.parse(tildeSuffix: suffix);
    afterTildeSuffix = tsObj.suffixWithoutTilde;
    //
    TildeSuffixObj ptsObj =
        TildeSuffixObj.parse(tildeSuffix: this.parentMatchSuffix);
    parentMatchAfterTildeSuffix = ptsObj.suffixWithoutTilde;
    //
    if (patchTildeCriterionName != null &&
        !NameUtils.isValidTildeFilterCriterionName(patchTildeCriterionName!) &&
        !NameUtils.isValidFilterCriterionName(patchTildeCriterionName!)) {
      throw TildeFilterCriterionNameInvalidError(
        tildeCriterionName: patchTildeCriterionName!,
      );
    }
  }
}
