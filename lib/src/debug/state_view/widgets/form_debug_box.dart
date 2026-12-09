import 'package:flutter/material.dart';
import 'package:flutter_artist_commons_ui/flutter_artist_commons_ui.dart';

import '../../../core/_core_/core.dart';
import '../../../core/_core_/_precheck_/__precheck.dart';

import '../options/_debug_form_options.dart';
import '_debug_box.dart';
import 'debug_style_utils.dart';
import 'widgets/class_def_viewable_info_widget.dart';
import 'widgets/form_mode_info_widget.dart';

class FormDebugBox extends BaseDebugBox {
  final BaseFormModel formModel;
  final DebugFormOptions options;

  const FormDebugBox({
    super.key,
    required this.formModel,
    required this.options,
  });

  @override
  List<Widget> getChildIconLabelTexts(BuildContext context) {
    FormModelStructure structure = formModel.formModelStructure;
    List<ManagedOptFormPropModel> optProps = structure.allManagedOptProps;
    Actionable<FormEnablePrecheck> actionable = formModel.checkFormEnable();
    FormEnablePrecheck? enablePrecheck = actionable.errCode;
    //
    List<Widget> list1 = [
      if (options.showClassDefinition)
        ClassDefViewableInfoWidget(
          classDefViewable: formModel,
          labelStyle: DebugStyleUtils.getLabelStyle0(context),
          textStyle: DebugStyleUtils.getTextStyle0(context),
        ),
      if (options.showFormUiActive)
        IconLabelText(
          label: "Form UI Active?: ",
          text:
          "${formModel.ui.hasVisibleViews()}/${formModel.debug
              .loadTimeUiActive}*",
          labelStyle: DebugStyleUtils.getLabelStyle0(context),
          textStyle: DebugStyleUtils.getTextStyle0(context),
        ),
      if (options.showFormEnable)
        Tooltip(
          message: enablePrecheck?.getInfo() ?? "",
          child: IconLabelText(
            label: "Form Enable?: ",
            text: "${formModel.isEnabled()}",
            labelStyle: DebugStyleUtils.getLabelStyle0(context),
            textStyle: DebugStyleUtils.getTextStyle0(context),
          ),
        ),
      if (options.showFormDataState)
        IconLabelText(
          label: "Form State: ",
          text: formModel.dataState.toBriefInfo(),
          labelStyle: DebugStyleUtils.getLabelStyle(context),
          textStyle: DebugStyleUtils.getTextStyle(context),
        ),
      if (options.showFormMode)
        FormModeInfoWidget(
          formModel: formModel,
          labelStyle: DebugStyleUtils.getLabelStyle(context),
          textStyle: DebugStyleUtils.getTextStyle(context),
        ),
      if (options.showFormLoadCount)
        IconLabelText(
          label: "Form Load Count: ",
          text: formModel.debug.loadCount.toString(),
          labelStyle: DebugStyleUtils.getLabelStyle(context),
          textStyle: DebugStyleUtils.getTextStyle(context),
        ),
      if (options.showFormActivityCount)
        IconLabelText(
          label: "Form Activity Count: ",
          text: formModel.debug.formActivityCount.toString(),
          labelStyle: DebugStyleUtils.getLabelStyle(context),
          textStyle: DebugStyleUtils.getTextStyle(context),
        ),
      if (options.showFormDirty)
        IconLabelText(
          label: "Form Dirty: ",
          text: formModel.isDirty().toString(),
          labelStyle: DebugStyleUtils.getLabelStyle0(context),
          textStyle: DebugStyleUtils.getTextStyle0(context),
        ),
    ];

    List<Widget> list2 = [
      if (options.showFormProps && optProps.isNotEmpty)
        ...optProps.map(
              (optProp) =>
              IconLabelText(
                label: "Load Count (${optProp.propName}): ",
                text: optProp.loadCount.toString(),
                labelStyle: DebugStyleUtils.getLabelStyle0(context),
                textStyle: DebugStyleUtils.getTextStyle0(context),
              ),
        ),
    ];
    return [
      ...list1,
      if (options.showFormProps && optProps.isNotEmpty && list1.isNotEmpty)
        Divider(),
      if (options.showFormProps && optProps.isNotEmpty) ...list2,
    ];
  }
}
