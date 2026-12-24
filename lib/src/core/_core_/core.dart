import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:diacritic/diacritic.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/cupertino.dart' hide Action;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' hide Action;
import 'package:flutter/material.dart' as material;
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_artist/src/core/_core_/_precheck_/__precheck.dart';
import 'package:flutter_artist_commons_ui/flutter_artist_commons_ui.dart'
    as dialogs;
import 'package:flutter_artist_commons_ui/flutter_artist_commons_ui.dart';
import 'package:flutter_artist_core/flutter_artist_core.dart'
    hide FlutterArtistLocaleAdapter;
import 'package:flutter_artist_router/flutter_artist_router.dart';
import 'package:flutter_artist_styles/flutter_artist_styles.dart';
import 'package:flutter_artist_styles_inspector/flutter_artist_styles_inspector.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_localized_locales/flutter_localized_locales.dart';
import 'package:hive/hive.dart';
import 'package:stack_trace/stack_trace.dart';

import '../../debug/code_flow/__code_flow_const.dart';
import '../../debug/code_flow/_execution_trace_box_detail.dart';
import '../../debug/code_flow_helper/code_flow_export_utils.dart';
import '../../debug/dialog/_block_error_viewer_dialog.dart';
import '../../debug/dialog/_debug_state_dialog.dart';
import '../../debug/dialog/_debug_viewer_dialog.dart';
import '../../debug/dialog/_debug_feature_module_structure_inspector_dialog.dart';
import '../../debug/dialog/_error_viewer_dialog.dart';
import '../../debug/dialog/_code_flow_inspector_dialog.dart';
import '../../debug/dialog/_log_viewer_dialog.dart';
import '../../debug/dialog/_executor_dialog.dart';
import '../../debug/dialog/_form_error_viewer_dialog.dart';
import '../../debug/dialog/_debug_form_model_inspector_dialog.dart';
import '../../debug/dialog/_scalar_error_viewer_dialog.dart';
import '../../debug/dialog/_debug_app_inspector_dialog.dart';
import '../../debug/dialog/_debug_ui_context_inspector_dialog.dart';
import '../../debug/dialog/data_debug_dialog.dart';
import '../../debug/executor/model/_debug_x_root_queue_item.dart';
import '../../debug/executor/model/_debug_execution_unit.dart';
import '../../debug/menu/_debug_menu_builder.dart';
import '../../debug/app/_block_or_scalar.dart';
import '../../debug/state_view/_debug_block_state_view.dart';
import '../../debug/state_view/_debug_filter_model_state_view.dart';
import '../../debug/state_view/_debug_process_state_view.dart';
import '../../debug/state_view/_debug_scalar_state_view.dart';
import '../../debug/state_view/_debug_task_state_view.dart';
import '../../debug/state_view/dialogs/block_item_sync_session_state_dialog.dart';
import '../../debug/state_view/dialogs/block_sync_session_state_dialog.dart';
import '../../debug/state_view/options/_debug_block_options.dart';
import '../../debug/state_view/options/_debug_filter_options.dart';
import '../../debug/state_view/options/_debug_form_options.dart';
import '../../debug/state_view/options/_debug_pagination_options.dart';
import '../../debug/state_view/options/_debug_process_options.dart';
import '../../debug/state_view/options/_debug_scalar_options.dart';
import '../../debug/state_view/options/_debug_stage_options.dart';
import '../../debug/state_view/options/_debug_task_options.dart';
import '../../debug/utils/_debug.dart';
import '../action/__action.dart';
import '../annotation/annotation.dart';
import '../built_in/__built_in_model.dart';

import '../error/_block_error_info.dart';
import '../error/_dev_error.dart';
import '../error/_filter_error_info.dart';
import '../error/_lov_model_error_info.dart';
import '../error/_process_error_info.dart';
import '../error/_stage_error_info.dart';
import '../error/_task_error_info.dart';
import '../error/filter/filter_method_error.dart';
import '../error/form/form_method_error.dart';
import '../error/form_register/form_prop_duplicate_name_error.dart';
import '../error/_form_error_info.dart';
import '../error/_scalar_error_info.dart';
import '../error/filter/filter_criterion_type_mismatch_error.dart';
import '../error/filter/filter_managed_opt_ms_mismatch_error.dart';
import '../error/filter_register/_filter_model_register_error.dart';
import '../error/form/form_managed_opt_ms_mismatch_error.dart';
import '../error/form/form_prop_type_mismatch_error.dart';
import '../error/form_register/form_prop_invalid_name_error.dart';
import '../widgets/__widgets.dart';
import '_quick_/__quick.dart';
import '_enums_/_enums.dart';
import '_execution_unit_calc_/_calculator_/_calc.dart';
import '_precheck_utils_/__precheck_utils.dart';
import '_sync_/_block_sync_session_snapshot.dart';
import '_mnemonic_/_utils_/_data_grid_navigation_utils.dart';
import '_mnemonic_/_utils_/_form_focus_traversal_utils.dart';
import '_utils_/block_data_state_utils.dart';
import '_utils_/check_next_stage_utils.dart';
import '_utils_/process_data_state_utils.dart';
import '_utils_/data_type_event_utils.dart';
import '../icon/icon_constants.dart';
import '../isar/fa_isar_storage.dart';
import '../isar/fa_metadata.dart';
import '../logger/_logger.dart';
import '../notification/sse/sse_notification_service.dart';
import '../pagination/number/number_pagination.dart';
import '../typedef/typedefs.dart';
import '../utils/__utils.dart';

import '../event/broadcast_backend_events_action.dart';

import '../notification/firebase/firebase_notification_service.dart';
import '_utils_/block_query_state_calculator.dart';
import '_utils_/block_form_data_state_utils.dart';
import '_utils_/scalar_data_state_utils.dart';
import '_utils_/scalar_query_state_calculator.dart';
import '_utils_/task_form_data_state_utils.dart';

part '../../startup_error_viewer.dart';

part '_bridge.dart';

part '__core__/___core.dart';

part '_v1_/_activity_v1.dart';

part '__core__/_background_executor.dart';

part '_debug_info_/_block_debug_info.dart';

part '_debug_info_/_process_debug_info.dart';

part '__core__/_block.dart';

part '__core__/_lov_model.dart';

part '__core__/_dataset_model.dart';

part '__core__/_block_current_item_model.dart';

part '__core__/_block_ancestor_context.dart';

part '__core__/_view_context_type.dart';

part '_ui_/_stage_view_/_stage_view.dart';

part '_ui_/_stage_view_/_stage_view_builder.dart';

part '_ui_/_stage_view_/_welcome_stage_view.dart';

part '_ui_/_process_view_/_process_view.dart';

part '_ui_/_process_view_/_process_stages_view_switcher.dart';

part '_ui_/_mnemonic_control_/_fa_mnemonic_entry.dart';

part '_ui_/_mnemonic_control_/_fa_mnemonic_conflict_dialog.dart';

part '_ui_/_mnemonic_control_/_fa_mnemonic_registry.dart';

part '_ui_/_mnemonic_control_/_mnemonic_control_builder.dart';

part '_ui_/_mnemonic_control_/_mnemonic_control.dart';

part '_ui_/_mnemonic_control_/_typedefs.dart';

part '_ui_/_process_view_/_process_stages_view_switcher_builder.dart';

part '_ui_/_process_view_/_base_process_stages_view_switcher_builder.dart';

part '_ui_/_process_view_/_process_view_builder.dart';

part '_ui_/_process_view_/_welcome_process_stages_view_switcher_builder.dart';

part '_ui_/_process_view_/_welcome_process_stages_view_switcher.dart';

part '_ui_/_task_view/_task_view.dart';

part '_ui_/_task_view/_task_view_builder.dart';

part '_ui_/_view_focus_/_view_focus_utils.dart';

part '_ui_/_view_focus_/_focusable_view_region.dart';

part '_ui_/_view_focus_/_region_dispatcher.dart';

part '_ui_com_/_activity_ui_components.dart';

part '_ui_com_/_stage_ui_components.dart';

part '_ui_com_/_task_ui_components.dart';

part '_ui_com_/_work_node_ui_components.dart';

part '_ui_com_/_process_ui_components.dart';

part '_ui_com_/_lov_ui_components.dart';

part '__core__/_process_transition_result.dart';

part '__core__/_process_data.dart';

part '__core__/_stage_data.dart';

part '__core__/_task_data.dart';

part '__core__/_user_workspace_state.dart';

part '__core__/_process.dart';

part '__core__/_work_node.dart';

part '__core__/_task.dart';

part '__core__/_activity.dart';

part '_execution_intent_/filter_model_execution_intent.dart';

part '_execution_intent_/form_model_execution_intent.dart';

part '_execution_intent_/block_execution_intent.dart';

part '_execution_intent_/lov_execution_intent.dart';

part '_execution_intent_/block_current_item_model_execution_intent.dart';

part '_execution_intent_/scalar_execution_intent.dart';

part '_execution_intent_/_execution_intent.dart';

part '_execution_intent_/storage_execution_intent.dart';

part '_execution_unit_calc_/_model_/_filter_model_neu_model.dart';

part '_execution_unit_calc_/_model_/_block_form_model_neu_model.dart';

part '_execution_unit_calc_/_model_/_stage_form_neu_model.dart';

part '_execution_unit_calc_/_model_/_task_form_model_neu_model.dart';

part '_execution_unit_calc_/_model_/_block_current_item_model_neu_model.dart';

part '_execution_unit_calc_/_model_/_block_neu_model.dart';

part '_execution_unit_calc_/_model_/_lov_neu_model.dart';

part '_execution_unit_calc_/_model_/_scalar_neu_model.dart';

part '_execution_unit_calc_/_model_/_process_neu_model.dart';

part '_execution_unit_calc_/_model_/_stage_neu_model.dart';

part '_execution_unit_calc_/_model_/_task_neu_model.dart';

part '_execution_intent_/activity_v1_execution_intent.dart';

part '_execution_intent_/stage_execution_intent.dart';

part '_execution_intent_/process_execution_intent.dart';

part '_execution_intent_/task_execution_intent.dart';

part '__core__/_activity_structure.dart';

part '__core__/_process_structure.dart';

part '__core__/_stage.dart';

part '_config_/_process_config.dart';

part '_config_/_stage_config.dart';

part '_config_/_task_config.dart';

part '_data_state_/_stage_data_state.dart';

part '_data_state_/_task_data_state.dart';

part '_config_/_activity_config.dart';

part '_data_state_/_process_data_state.dart';

part '_debug_info_/_scalar_debug_info.dart';

part '_debug_info_/_task_debug_info.dart';

part '_debug_info_/_stage_debug_info.dart';

part '_data_state_/__data_state.dart';

part '__core__/_block_data.dart';

part '_data_state_/_lov_model_data_state.dart';

part '_data_state_/_block_data_state.dart';

part '_data_state_/_block_item_data_state.dart';

part '__core__/_coordinator.dart';

part '__core__/_drawer_controller.dart';

part '__core__/_block_current_data.dart';

part '../debug/_debug_utils.dart';

part '../debug/_debug_printer.dart';

part '../debug/_debug_options.dart';

part '__core__/_default_filter_model.dart';

part '_utils_/_reaction_processor.dart';

part '__core__/_log_listener.dart';

part '__core__/_feature_module.dart';

part '__core__/_feature_model.dart';

part '__core__/_form_host.dart';

part '__core__/_executor.dart';

part '_form_/__core__/_x_val.dart';

part '_form_/__core__/_form_patch.dart';

part '_form_/__core__/_form_patch_source.dart';

part '_form_/__core__/_form_output.dart';

part '_form_/__core__/_additional_form_related_data.dart';

part '_filter_/_filter_criteria.dart';

part '_filter_/_val_/__filter_x_val.dart';

part '_filter_/_val_/__filter_val.dart';

part '_filter_/_utils_/_filter_condition_pruner_utils.dart';

part '_filter_/_def_/_filter_criterion_def.dart';

part '_filter_/_val_/_simple_val.dart';

part '_filter_/_def_/_filter_criteria_def.dart';

part '_filter_/_def_/_tilde_filter_criterion_config.dart';

part '_filter_/_model_/__filter_condition_model.dart';

part '_filter_/_def_/_filter_condition_def.dart';

part '_filter_/_name_/_tilde_obj.dart';

part '_filter_/_name_/_tilde_suffix_obj.dart';

part '_filter_/_name_/_filter_criterion_name_obj.dart';

part '_filter_/_name_/_filter_field_name_obj.dart';

part '_filter_/_filter_patch.dart';

part '_data_state_/_filter_data_state.dart';

part '_filter_/_filter_model.dart';

part '_filter_/_filter_criteria_and_map_value.dart';

part '_form_/__core__/_form_leave_safely.dart';

part '_form_/__core__/_form_model_snapshot.dart';

part '_data_state_/_form_data_state.dart';

part '_form_/__core__/_base_form_model.dart';

part '_form_/__core__/_work_node_form_model.dart';

part '_form_/_block_form_/_block_form_model.dart';

part '_form_/_stage_form_/_stage_form_model.dart';

part '_form_/_task_form_/_task_form_model.dart';

part '_sort_/_model_/_client_side_sort_model.dart';

part '_sort_/_model_/_server_side_sort_model.dart';

part '_sort_/_sort_model.dart';

part '_sort_/_sort_model_builder.dart';

part '__core__/_storage_core.dart';

part '__core__/_processed_query_result.dart';

part '__core__/_projection_manager.dart';

part '__core__/_lazy_ui_component_trigger_queue.dart';

part '_config_/_app_configuration.dart';

part '_config_/_app_config.dart';

part '_config_/_debug_register.dart';

part '__core__/_projection_family.dart';

part '__core__/_scalar.dart';

part '_data_state_/_scalar_data_state.dart';

part '__core__/_scalar_value_wrap.dart';

part '__core__/_shelf.dart';

part '_debug_info_/_shelf_debug_info.dart';

part '_debug_info_/_activity_debug_info.dart';

part '__core__/_dialog_deferral_result.dart';

part '_sync_/_debug_block_sync_session_state.dart';

part '_sync_/_debug_scalar_sync_session_state.dart';

part '_utils_/_block_event_dispatch_plan_resolver.dart';

part '_plan_/_block_query_plan.dart';

part '_plan_/_block_event_dispatch_plan.dart';

part '_plan_/_scalar_query_plan.dart';

part '__core__/_shelf_block_scalar_type.dart';

part '__core__/_shelf_structure.dart';

part '__core__/_single_item_block.dart';

part '_sort_/_sortable_criteria.dart';

part '_sort_/_sort_criterion.dart';

part '_sort_/_sortable_criterion.dart';

part '_sort_/_sort_criteria.dart';

part '__core__/_storage.dart';

part '__core__/_desk.dart';

part '__core__/_desk_core.dart';

part '_v1_/_desk_core_v1.dart';

part '_utils_/_event_helper.dart';

part '_utils_/_event_dispatcher.dart';

part '__core__/_suggested_selection.dart';

part '_code_flow_/_execution_trace.dart';

part '_code_flow_/_code_flow_logger.dart';

part '_code_flow_/_trace_step.dart';

part '_code_flow_/_func_call_info.dart';

part '_code_flow_/_func_call_info_utils.dart';

part '_config_/_block_viewport_sync_config.dart';

part '_config_/_block_effective_config.dart';

part '_config_/_block_quick_item_update_action_config.dart';

part '_config_/_block_config.dart';

part '_config_/_lov_model_config.dart';

part '_config_/_overlay_cursor_config.dart';

part '_config_/_coordinator_config.dart';

part '_config_/_event_config.dart';

part '_event_/_block_received_event_info.dart';

part '_event_/_scalar_received_event_info.dart';

part '_event_/_block_event_reaction.dart';

part '_dialog_/_process_restart_confirm_dialog.dart';

part '_dialog_/_fa_detail_dialog.dart';

part '_dialog_/_forbidden_on_changed_dialog_/_forbidden_on_changed_models.dart';

part '_ui_/_field_on_changed_guard.dart';

part '_dialog_/_forbidden_on_changed_dialog_/_forbidden_on_changed_banner.dart';

part '_dialog_/_forbidden_on_changed_dialog_/__forbidden_on_changed_dialog.dart';

part '_dialog_/_task_restart_confirm_dialog.dart';

part '_config_/_filter_model_config.dart';

part '_config_/_filter_model_effective_config.dart';

part '_config_/_form_model_config.dart';

part '_event_/_scalar_event_reaction.dart';

part '_config_/_scalar_effective_config.dart';

part '_config_/_storage_backend_action_config.dart';

part '_config_/_type_ahead_search_config.dart';

part '_config_/_scalar_config.dart';

part '_config_/_shelf_config.dart';

part '_v1_/_x_activity_v1.dart';

part '_core_x_/_x_block.dart';

part '_core_x_/_x_block_current_item_model.dart';

part '__core__/__sequence.dart';

part '__core__/__class_def_viewable.dart';

part '__core__/__active_focus_region.dart';

part '__core__/__data_debugable.dart';

part '__core__/__mnemonic_scope.dart';

part '__core__/__overlay_feedback_proxy.dart';

part '__core__/__focus_tracker.dart';

part '_core_x_/_x_task.dart';

part '_core_x_/_x_stage.dart';

part '_core_x_/_x_process.dart';

part '_core_x_/_x_filter_model.dart';

part '_core_x_/_x_lov_model.dart';

part '_core_x_/_x_block_form_model.dart';

part '_core_x_/_x_task_form_model.dart';

part '_core_x_/_x_stage_form_model.dart';

part '_core_x_/_x_scalar.dart';

part '_core_x_/_root_queue_/_x_root_queue_item.dart';

part '_core_x_/_root_queue_/_x_shelf.dart';

part '_core_x_/_root_queue_/_x_activity.dart';

part '_sync_/_scalar_sync_session_state.dart';

part '_sync_/_block_sync_session_state.dart';

part '_sync_/_block_item_sync_session_state.dart';

part '_sync_/_debug_block_item_sync_session_state.dart';

part '_core_x_/_x_shelf_/_x_query_/__target_block_and_options.dart';

part '_core_x_/_x_shelf_/_x_query_/__target_lov_and_options.dart';

part '_core_x_/_x_shelf_/_x_query_/__target_scalar_and_options.dart';

part '_core_x_/_x_shelf_/_x_query_/_x_shelf_shelf_natural_query.dart';

part '_core_x_/_x_activity_/_x_exec_/__x_shelf_base_exec.dart';

part '_core_x_/_x_activity_/_x_exec_/_x_activity_activity_natural_exec.dart';

part '_core_x_/_x_activity_/_x_exec_/__target_task_and_options.dart';

part '_core_x_/_x_activity_/_x_exec_/__target_stage_and_options.dart';

part '_core_x_/_x_activity_/_x_exec_/_x_activity_stage_restart.dart';

part '_core_x_/_x_activity_/_x_exec_/_x_activity_process_start.dart';

part '_core_x_/_x_activity_/_x_exec_/_x_activity_task_restart.dart';

part '_core_x_/_x_activity_/_x_exec_/_x_activity_task_submit.dart';

part '_core_x_/_x_activity_/_x_exec_/_x_activity_stage_submit.dart';

part '_core_x_/_x_shelf_/_x_query_/_x_shelf_shelf_external_reaction.dart';

part '_core_x_/_x_shelf_/_x_query_/__x_shelf_base_query.dart';

part '_core_x_/_x_shelf_/_x_query_/_x_shelf_block_query.dart';

part '_core_x_/_x_shelf_/_x_query_/_x_shelf_lov_query.dart';

part '_core_x_/_x_shelf_/_x_query_/_x_shelf_block_query_empty.dart';

part '_core_x_/_x_shelf_/_x_query_/_x_shelf_filter_model_query.dart';

part '_core_x_/_x_shelf_/_x_shelf_form_model_save.dart';

part '_core_x_/_x_shelf_/_x_shelf_block_form_model_patch_form_fields.dart';

part '_core_x_/_x_shelf_/_x_shelf_block_multi_item_deletion.dart';

part '_core_x_/_x_shelf_/_x_shelf_block_item_deletion.dart';

part '_core_x_/_x_shelf_/_x_shelf_prepare_form_to_create_item.dart';

part '_core_x_/_x_shelf_/_x_shelf_block_clear_current_item.dart';

part '_core_x_/_x_shelf_/_x_shelf_block_quick_item_update.dart';

part '_core_x_/_x_shelf_/_x_shelf_block_quick_item_creation.dart';

part '_core_x_/_x_shelf_/_x_shelf_block_backend_action_execution.dart';

part '_core_x_/_x_shelf_/_x_shelf_block_set_item_as_current.dart';

part '_core_x_/_x_shelf_/_x_shelf_duplicate_current_item.dart';

part '_core_x_/_x_shelf_/_x_shelf_block_clear_items.dart';

part '_core_x_/_x_shelf_/_x_shelf_scalar_clear_value.dart';

part '_core_x_/_x_shelf_/_x_shelf_scalar_backend_action.dart';

part '_core_x_/_x_shelf_/_x_shelf_scalar_quick_extra_data_load_action.dart';

part '_core_x_/_x_shelf_/_x_query_/_x_shelf_scalar_query.dart';

part '_core_x_/_x_shelf_/_x_shelf_form_view_change.dart';

part '_core_x_/_x_activity_/_x_activity_form_view_change.dart';

part '_core_x_/_x_activity_/_x_activity_task_form_model_patch_form_fields.dart';

part '_core_x_/_x_shelf_/_x_shelf_filter_panel_change.dart';

part '_core_x_/_x_shelf_/_x_shelf_sort_panel_change.dart';

part '_core_x_/_x_app.dart';

part '_utils_/_block_current_item_resolver.dart';

part '_plan_/_block_current_item_plan.dart';

part '_fa_.dart';

part '_backstage.dart';

part '_filter_/_model_/_tilde_filter_criterion_model.dart';

part '_filter_/_model_/_calculated_tilde_filter_criterion_model.dart';

part '_debug_info_/_filter_model_debug_info.dart';

part '_filter_/_filter_patch_source.dart';

part '_filter_/_filter_model_structure.dart';

part '_filter_/_filter_model_snapshot.dart';

part '_filter_/_filter_condition_structure.dart';

part '_filter_/_filter_criteria_structure.dart';

part '_sort_/_def_/_sort_criterion_def.dart';

part '_sort_/_sortable_value.dart';

part '_sort_/_sort_model_structure.dart';

part '_filter_/_model_/_managed_opt_tilde_filter_criterion_model.dart';

part '_filter_/_model_/_managed_opt_ss_tilde_filter_criterion_model.dart';

part '_filter_/_model_/_managed_opt_ms_tilde_filter_criterion_model.dart';

part '_filter_/_model_/_lookup_opt_tilde_filter_criterion_model.dart';

part '_filter_/_model_/_lookup_opt_ms_tilde_filter_criterion_model.dart';

part '_filter_/_model_/_lookup_opt_ss_tilde_filter_criterion_model.dart';

part '_filter_/_model_/_plain_tilde_filter_criterion_model.dart';

part '_filter_/_model_/_plain_sv_tilde_filter_criterion_model.dart';

part '_filter_/_model_/_plain_mv_tilde_filter_criterion_model.dart';

part '_filter_/_model_/_opt_tilde_filter_criterion_model.dart';

part '_form_/__core__/_prop_model_/__form_prop_model.dart';

part '_form_/__core__/_def_/_form_prop_def.dart';

part '_form_/__core__/_name_/_form_prop_name_obj.dart';

part '_form_/__core__/_prop_model_/_calculated_form_prop_model.dart';

part '_debug_info_/_form_model_debug_info.dart';

part '_form_/__core__/_form_model_structure.dart';

part '_form_/__core__/_prop_model_/_managed_opt_form_prop_model.dart';

part '_form_/__core__/_prop_model_/_lookup_opt_form_prop_model.dart';

part '_form_/__core__/_prop_model_/_lookup_opt_ms_form_prop_model.dart';

part '_form_/__core__/_prop_model_/_lookup_opt_ss_form_prop_model.dart';

part '_form_/__core__/_prop_model_/_managed_opt_ss_form_prop_model.dart';

part '_form_/__core__/_prop_model_/_opt_form_prop_model.dart';

part '_form_/__core__/_prop_model_/_managed_opt_ms_form_prop_model.dart';

part '_form_/__core__/_prop_model_/_plain_form_prop_model.dart';

part '__core__/_value_wrap.dart';

part '_clock_/_fa_clock.dart';

part '__core__/_catalog_access_guard.dart';

part '_gc_/_garbage_collector.dart';

part '_gc_/_garbage_scheduler.dart';

part '_globals_/_globals_manager.dart';

part '_mnemonic_/_focus_nav.dart';

part '_theme_/_theme_manager.dart';

part '_locale_/_locale_profile.dart';

part '_locale_/_locale_manager.dart';

part '_locale_/_flutter_artist_locale_adapter.dart';

part '_v1_/_login_activity_v1.dart';

part '../notification/simple/_simple_notification_service.dart';

part '_observer_/_navigator_observer.dart';

part '_overlay_/material_overlay_adapter.dart';

part '_overlay_/_overlay_layer.dart';

part '_overlay_/_overlay_handler.dart';
part '_overlay_/_overlay_feedback.dart';
part '_overlay_/__overlay_adapter.dart';
part '_overlay_/_overlay_adapter_extension.dart';

part '_execution_unit_step_/block_operation_step.dart';

part '_execution_unit_result_/_block_eur/_block_refresh_current_item_result.dart';

part '_execution_unit_result_/_block_eur/__block_execution_unit_result.dart';

part '_execution_unit_result_/__execution_unit_result.dart';

part '_execution_unit_result_/_scalar_eur/_scalar_load_extra_data_result.dart';

part '_execution_unit_result_/_shelf_deferred_event_execution_result.dart';

part '_execution_unit_result_/_form_eur/_form_model_patch_form_fields_result.dart';

part '_execution_unit_result_/_background_action_result.dart';

part '_execution_unit_result_/_block_eur/_block_clear_items_result.dart';

part '_execution_unit_result_/_block_eur/_block_duplicate_item_result.dart';

part '_execution_unit_result_/_block_eur/_block_clear_current_item_result.dart';

part '_execution_unit_result_/_scalar_eur/_scalar_clear_value_result.dart';

part '_execution_unit_result_/_block_eur/_block_item_creation_result.dart';

part '_execution_unit_result_/_block_eur/_block_set_current_item_result.dart';

part '_execution_unit_result_/_block_eur/_block_item_deletion_result.dart';

part '_execution_unit_result_/_block_eur/_block_item_edit_result.dart';

part '_execution_unit_result_/_block_eur/_block_items_deletion_result.dart';

part '_execution_unit_result_/_block_eur/_block_query_empty_result.dart';

part '_execution_unit_result_/_block_eur/_block_query_result.dart';

part '_execution_unit_result_/_lov_eur/_lov_query_result.dart';

part '_execution_unit_result_/_lov_eur/_lov_clear_items_result.dart';

part '_execution_unit_result_/_block_eur/_block_backend_action_result.dart';

part '_execution_unit_result_/_block_eur/_block_quick_item_creation_result.dart';

part '_execution_unit_result_/_block_eur/_block_quick_item_update_result.dart';

part '_execution_unit_result_/_form_eur/_form_model_data_load_result.dart';

part '_execution_unit_result_/_form_eur/_form_model_view_changed_result.dart';

part '_execution_unit_result_/_filter_eur/_filter_model_data_load_result.dart';

part '_execution_unit_result_/_filter_eur/_filter_model_query_result.dart';

part '_execution_unit_result_/_form_eur/_form_model_save_result.dart';

part '_execution_unit_result_/_activity_result.dart';

part '_execution_unit_result_/_scalar_eur/_scalar_query_result.dart';

part '_execution_unit_result_/_task_eur/_task_submit_result.dart';

part '_execution_unit_result_/_task_eur/_task_restart_result.dart';

part '_execution_unit_result_/_process_eur/_process_restart_result.dart';

part '_execution_unit_result_/_process_eur/_process_determine_next_stage_result.dart';

part '_execution_unit_result_/_stage_eur/_stage_submit_result.dart';

part '_execution_unit_result_/_stage_eur/_stage_load_init_data_result.dart';

part '_execution_unit_result_/_storage_backend_action_result.dart';

part '_execution_unit_/__shelf_member_resulted_execution_unit.dart';

part '_execution_unit_/__activity_member_resulted_execution_unit.dart';

part '_execution_unit_/___execution_unit.dart';

part '_execution_unit_/__shelf_member_execution_unit.dart';

part '_core_x_/_root_queue_/__x_root_queue.dart';

part '_execution_unit_/shelf_member/_block_clear_items_execution_unit.dart';

part '_execution_unit_/lov/_lov_clear_items_execution_unit.dart';

part '_execution_unit_/shelf_member/_scalar_clear_execution_unit.dart';

part '_execution_unit_/shelf_member/_block_current_item_model_clear_current_execution_unit.dart';

part '_execution_unit_/shelf_member/_block_item_deletion_execution_unit.dart';

part '_execution_unit_/__activity_v1_member_execution_unit.dart';

part '_execution_unit_/__activity_member_execution_unit.dart';

part '_execution_unit_/shelf_member/_block_multi_item_deletion_execution_unit.dart';

part '_execution_unit_/shelf_member/_block_current_item_model_prepare_form_to_create_item_execution_unit.dart';

part '_execution_unit_/shelf_member/_block_current_item_model_duplicate_current_item_execution_unit.dart';

part '_execution_unit_/shelf_member/_block_query_execution_unit.dart';

part '_execution_unit_/lov/_lov_query_execution_unit.dart';

part '_execution_unit_/activity_member/_default_activity_v1_execution_unit.dart';

part '_execution_unit_/activity_member/_task_submit_execution_unit.dart';

part '_execution_unit_/activity_member/_stage_submit_execution_unit.dart';

part '_execution_unit_/activity_member/_task_form_model_load_data_execution_unit.dart';

part '_execution_unit_/activity_member/_stage_form_model_load_data_execution_unit.dart';

part '_execution_unit_/activity_member/_task_form_view_change_execution_unit.dart';

part '_execution_unit_/activity_member/_stage_form_view_change_execution_unit.dart';

part '_execution_unit_/activity_member/_task_form_model_patch_form_fields_execution_unit.dart';

part '_execution_unit_/activity_member/_stage_form_model_patch_form_fields_execution_unit.dart';

part '_execution_unit_/activity_member/_stage_load_init_data_execution_unit.dart';

part '_execution_unit_/activity_member/_task_load_init_data_execution_unit.dart';

part '_execution_unit_/activity_member/_process_restart_execution_unit.dart';

part '_execution_unit_/activity_member/_process_determine_next_stage_execution_unit.dart';

part '_execution_unit_/shelf_member/_block_backend_action_execution_unit.dart';

part '_execution_unit_/shelf_member/_block_quick_item_creation_execution_unit.dart';

part '_execution_unit_/shelf_member/_block_quick_item_update_execution_unit.dart';

part '_execution_unit_/shelf_member/_block_current_item_model_set_item_as_current_execution_unit.dart';

part '_execution_unit_/shelf_member/_filter_panel_change_execution_unit.dart';

part '_execution_unit_/shelf_member/_block_form_model_patch_form_fields_execution_unit.dart';

part '_execution_unit_/shelf_member/_filter_model_load_data_execution_unit.dart';

part '_execution_unit_/shelf_member/_block_form_model_load_data_execution_unit.dart';

part '_execution_unit_/shelf_member/_form_model_save_form_execution_unit.dart';

part '_execution_unit_/shelf_member/_block_form_view_change_execution_unit.dart';

part '_execution_unit_/shelf_member/_scalar_load_extra_data_quick_action_execution_unit.dart';

part '_execution_unit_/shelf_member/_scalar_query_execution_unit.dart';

part '_execution_unit_/storage/_storage_backend_action_execution_unit.dart';

part '_ui_/__context_provider_view.dart';

part '_ui_/__context_provider_view_state.dart';

part '_ui_/_process_view_/__process_stages_view_switcher_scope.dart';

part '_mnemonic_/_control_mnemonic.dart';

part '_mnemonic_/_handler_/_block_mnemonic_handler.dart';

part '_mnemonic_/_handler_/_scalar_mnemonic_handler.dart';

part '_mnemonic_/_utils_/_region_traversal_utils.dart';

part '_mnemonic_/_handler_/_task_mnemonic_handler.dart';

part '_mnemonic_/_handler_/_prozess_mnemonic_handler.dart';

part '_mnemonic_/_handler_/_filter_mnemonic_handler.dart';

part '_mnemonic_/_global_focus_guard.dart';

part '_mnemonic_/_dialogs_/_keyboard_shortcuts_dialog.dart';

part '_mnemonic_/_mnemonic_dispatcher.dart';

part '_ui_/__error_message_view.dart';

part '_v1_/_activity_v1_section_view.dart';

part '_v1_/_activity_v1_section_view_builder.dart';

part '_navigation_intent_/_navigation_to_intent.dart';

part '_navigation_intent_/_navigation_off_intent.dart';

part '_navigation_intent_/_navigation_off_all_intent.dart';

part '_navigation_intent_/_navigation_pop_intent.dart';

part '_navigation_intent_/_navigation_open_drawer_intent.dart';

part '_navigation_intent_/_navigation_close_all_dialogs_intent.dart';

part '_navigation_intent_/_navigation_custom_intent.dart';

part '_navigation_intent_/_navigation_open_end_drawer_intent.dart';

part '_navigation_intent_/_navigation_show_dialog_intent.dart';

part '_navigation_context_/_screen_navigation_context.dart';

part '_navigation_intent_/__navigation_intent.dart';

part '_login_/_session_establisher.dart';

part '_ui_/_control_bar_/__base_control_bar.dart';

part '_ui_/_control_bar_/__control_bar_style.dart';

part '_ui_/_control_bar_/_task_control_bar.dart';

part '_ui_/_control_bar_item_/__control_bar_item.dart';

part '_ui_/_control_bar_item_/_block_control_bar_item.dart';

part '_ui_/_control_bar_item_/_scalar_control_bar_item.dart';

part '_ui_/_control_bar_item_/_task_control_bar_item.dart';

part '_ui_/_control_bar_item_/_filter_control_bar_item.dart';

part '_ui_/_control_bar_item_/_process_control_bar_item.dart';

part '_ui_/_control_bar_/__base_control_bar_state.dart';

part '_ui_/_config_/_control_bar_config_/_filter_control_bar_config.dart';

part '_ui_/_control_bar_/_filter_control_bar.dart';

part '_ui_/_control_bar_/_process_control_bar.dart';

part '_ui_/_control_bar_/_block_control_bar.dart';

part '_ui_/_config_/_vew_config_/_block_form_view_config.dart';

part '_ui_/_config_/_vew_config_/_task_form_view_config.dart';

part '_ui_/_config_/_vew_config_/__view_config.dart';

part '_ui_/_config_/_vew_config_/__focus_indicator_config.dart';

part '_ui_/_config_/_vew_config_/__form_view_config.dart';

part '_ui_/_config_/_vew_config_/_block_items_view_config.dart';

part '_ui_/_config_/_vew_config_/_process_view_config.dart';

part '_ui_/_config_/_vew_config_/_task_view_config.dart';

part '_ui_/_config_/_vew_config_/_process_form_view_config.dart';

part '_ui_/_config_/_vew_config_/_block_section_view_config.dart';

part '_ui_/_config_/_vew_config_/_storage_section_view_config.dart';

part '_ui_/_config_/_vew_config_/_sort_panel_config.dart';

part '_ui_/_config_/_vew_config_/_scalar_section_view_config.dart';

part '_ui_/_config_/_vew_config_/_scalar_value_view_config.dart';

part '_ui_/_config_/_vew_config_/_block_item_detail_view_config.dart';

part '_ui_/_config_/_vew_config_/_filter_panel_config.dart';

part '_ui_/_config_/_vew_config_/_lov_selected_items_bar_config.dart';

part '_ui_/_config_/_vew_config_/_mnemonic_control_config.dart';

part '_ui_/_config_/_vew_config_/_lov_view_config.dart';

part '_ui_/_config_/_vew_config_/_pagination_config.dart';

part '_ui_/_config_/_vew_config_/_number_pagination_config.dart';

part '_ui_/_control_bar_/_scalar_control_bar.dart';

part '_ui_/_config_/_control_bar_config_/_scalar_control_bar_config.dart';

part '_ui_/_config_/_control_bar_config_/_process_control_bar_config.dart';

part '_ui_/_config_/_control_bar_config_/_task_control_bar_config.dart';

part '_ui_/_config_/_control_bar_config_/_block_control_bar_config.dart';

part '_ui_/_config_/_control_bar_config_/__control_bar_config.dart';

part '_ui_/_block_view_/_block_section_view.dart';

part '_ui_/_block_view_/_item_view_/_item_view_anchor.dart';

part '_ui_/_block_view_/_block_section_view_builder.dart';

part '_ui_/_block_view_/_item_view_/_active_item_highlight_marker.dart';

part '_ui_/_block_view_/_item_view_/_mounted_item_group.dart';

part '_ui_/_block_view_/_item_view_/_type_ahead_matcher.dart';

part '_ui_/_block_view_/_item_view_/_type_ahead_match_dot.dart';

part '_ui_/_block_view_/_item_view_/_item_view_scope.dart';

part '_ui_/_block_view_/_item_view_/_type_ahead_search_badge.dart';

part '_ui_/_block_view_/_item_view_/_item_view_utils.dart';

part '_ui_/_block_view_/_item_view_/_item_view_registry.dart';

part '_ui_/_block_view_/_block_item_detail_view.dart';

part '_ui_/_block_view_/_block_item_detail_view_builder.dart';

part '_ui_/_block_view_/_block_items_view.dart';

part '_ui_/_lov_view_/_lov_items_view_builder.dart';

part '_ui_/_lov_view_/__lov_view_render_scope.dart';

part '_ui_/_lov_view_/_lov_items_view.dart';

part '_ui_/_lov_view_/_form_builder_lov_field.dart';

part '_ui_/_lov_view_/_lov_picker_dialog.dart';

part '_ui_/_lov_view_/_lov_selected_items_bar.dart';

part '_ui_/_lov_view_/_lov_selected_items_bar_style.dart';

part '_ui_/_lov_view_/_lov_field_style.dart';

part '_ui_/_block_view_/_block_items_view_builder.dart';

part '_ui_/_control_bar_item_/__control_bar_button.dart';

part '_ui_/_control_bar_helper_/_control_bar_helper.dart';

part '_ui_/_dev_container.dart';

part '_ui_/_filter_panel_/_filter_panel.dart';

part '_ui_/_filter_panel_/_filter_panel_builder.dart';

part '_ui_/_sort_panel_/_sort_panel_builder.dart';

part '_ui_/_sort_panel_/_sort_panel.dart';

part '_ui_/_form_view_/_block_form_view.dart';

part '_ui_/_form_view_/_process_stage_form_view_switcher.dart';

part '_ui_/_form_view_/_stage_form_view.dart';

part '_ui_/_form_view_/_task_form_view.dart';

part '_ui_/_form_view_/_base_form_view_builder.dart';

part '_ui_/_form_view_/_block_form_view_builder.dart';

part '_ui_/_form_view_/_form_creation_mode_banner.dart';

part '_ui_/_form_view_/_stage_form_view_builder.dart';

part '_ui_/_form_view_/_task_form_view_builder.dart';

part '_ui_/_form_view_/_process_stage_form_view_switcher_builder.dart';

part '_ui_/_logged_in_user_builder.dart';

part '_ui_/_notification_button_builder.dart';

part '_ui_/_block_pagination_/_block_number_pagination.dart';

part '_ui_/_block_pagination_/_block_pagination.dart';

part '_ui_/_quick_suggestion_bar.dart';

part '_ui_/_quick_suggestion_bar_utils.dart';

part '_ui_/_quick_suggestion_button.dart';

part '_ui_/_storage_view_/_storage_section_view.dart';

part '_ui_/_storage_view_/_storage_section_view_builder.dart';

part '_ui_/_scalar_view_/_scalar_value_view.dart';

part '_ui_/_scalar_view_/_scalar_value_view_builder.dart';

part '_ui_/_scalar_view_/_scalar_section_view.dart';

part '_ui_/_scalar_view_/_scalar_section_view_builder.dart';

part '_ui_/_execution_progress_view_builder.dart';

part '_ui_/_x_state.dart';

part '_ui_com_/__ui_components.dart';

part '_ui_com_/__ui_components_debug.dart';

part '_ui_com_/__module_ui_components.dart';

part '_v1_/_activity_v1_ui_components.dart';

part '_ui_com_/_block_ui_components.dart';

part '_ui_com_/_filter_ui_components.dart';

part '_ui_com_/_sort_ui_components.dart';

part '_ui_com_/_form_ui_components.dart';

part '_ui_com_/_logged_in_user_ui_components.dart';

part '_ui_com_/_scalar_ui_components.dart';

part '_ui_com_/_shelf_ui_components.dart';

part '_ui_com_/_storage_ui_components.dart';

part '_utils_/_app_fatal_error_utils.dart';

part '_utils_/_block_query_strategy_resolver.dart';

part '_utils_/_scalar_query_strategy_resolver.dart';

part '_xdata_/_x_data.dart';

part '_xdata_/_list_x_data.dart';

part '_xdata_/_tree_x_data.dart';

// *****************************************************************************
// *****************************************************************************

class AbstractMethodAnnotation {
  const AbstractMethodAnnotation();
}

class OverridableMethodAnnotation {
  const OverridableMethodAnnotation();
}

class _RootMethodAnnotation {
  const _RootMethodAnnotation();
}

class _InternalEventReactAnnotation {
  const _InternalEventReactAnnotation();
}

class _ShelfExternalAnnotation {
  const _ShelfExternalAnnotation();
}

class _ReturnExecutionUnitResultMethodAnnotation {
  const _ReturnExecutionUnitResultMethodAnnotation();
}

class _PrecheckPrivateMethod {
  const _PrecheckPrivateMethod();
}

class _PrecheckMethod {
  const _PrecheckMethod();
}

class _IsAllowPrivateMethodAnnotation {
  const _IsAllowPrivateMethodAnnotation();
}

class _ExecutionUnitClassAnnotation {
  const _ExecutionUnitClassAnnotation();
}

class _ActivityAnnotation {
  const _ActivityAnnotation();
}

class _ExecutionUnitMethodAnnotation {
  const _ExecutionUnitMethodAnnotation();
}

class _ImportantMethodAnnotation {
  final String message;

  const _ImportantMethodAnnotation(this.message);
}

class _MayThrowFormTempErrorAnnotation {
  const _MayThrowFormTempErrorAnnotation();
}

class _BlockPrepareFormToCreateItemAnnotation {
  const _BlockPrepareFormToCreateItemAnnotation();
}

class _BlockSetItemAsCurrentAnnotation {
  const _BlockSetItemAsCurrentAnnotation();
}

class _BlockClearItemsAnnotation {
  const _BlockClearItemsAnnotation();
}

class _BlockClearCurrentItemAnnotation {
  const _BlockClearCurrentItemAnnotation();
}

class _BlockQueryNextPageAnnotation {
  const _BlockQueryNextPageAnnotation();
}

class _BlockQueryPreviousPageAnnotation {
  const _BlockQueryPreviousPageAnnotation();
}

class _BlockQueryMorePageAnnotation {
  const _BlockQueryMorePageAnnotation();
}

class _BlockQueryAnnotation {
  const _BlockQueryAnnotation();
}

class _BlockQueryAndPrepareToEditAnnotation {
  const _BlockQueryAndPrepareToEditAnnotation();
}

class _BlockQueryAndPrepareToCreateAnnotation {
  const _BlockQueryAndPrepareToCreateAnnotation();
}

class _BlockSelectFirstItemAsCurrentAnnotation {
  const _BlockSelectFirstItemAsCurrentAnnotation();
}

class _BlockSelectNextItemAsCurrentAnnotation {
  const _BlockSelectNextItemAsCurrentAnnotation();
}

class _BlockSelectPreviousItemAsCurrentAnnotation {
  const _BlockSelectPreviousItemAsCurrentAnnotation();
}

class _BlockDeleteSelectedItemsAnnotation {
  const _BlockDeleteSelectedItemsAnnotation();
}

class _BlockDeleteCheckedItemsAnnotation {
  const _BlockDeleteCheckedItemsAnnotation();
}

class _BlockDeleteCurrentItemAnnotation {
  const _BlockDeleteCurrentItemAnnotation();
}

class _BlockDeleteItemAnnotation {
  const _BlockDeleteItemAnnotation();
}

class _BlockDeleteItemsAnnotation {
  const _BlockDeleteItemsAnnotation();
}

class _BlockRefreshCurrentItemAnnotation {
  const _BlockRefreshCurrentItemAnnotation();
}

class _FormModelPatchFormFieldsAnnotation {
  const _FormModelPatchFormFieldsAnnotation();
}

class _FormModelSaveFormAnnotation {
  const _FormModelSaveFormAnnotation();
}

class _BlockFormModelLoadDataAnnotation {
  const _BlockFormModelLoadDataAnnotation();
}

class _TaskFormModelLoadDataAnnotation {
  const _TaskFormModelLoadDataAnnotation();
}

class _StageFormModelLoadDataAnnotation {
  const _StageFormModelLoadDataAnnotation();
}

class _FormViewChangeAnnotation {
  const _FormViewChangeAnnotation();
}

class _SortModelChangedAnnotation {
  const _SortModelChangedAnnotation();
}

class _FilterModelLoadDataAnnotation {
  const _FilterModelLoadDataAnnotation();
}

class _FilterPanelChangeAnnotation {
  const _FilterPanelChangeAnnotation();
}

class _ScalarQueryAnnotation {
  const _ScalarQueryAnnotation();
}

class _ScalarClearValueAnnotation {
  const _ScalarClearValueAnnotation();
}

// ******* Scalar QuickAction (START) ******************************************

class _StorageBackendActionAnnotation {
  const _StorageBackendActionAnnotation();
}

class _ScalarLoadExtraDataQuickActionAnnotation {
  const _ScalarLoadExtraDataQuickActionAnnotation();
}

// ******* Scalar QuickAction (END) ********************************************

// ******* Block QuickAction (START) *******************************************

class _BlockBackendActionAnnotation {
  const _BlockBackendActionAnnotation();
}

class _BlockQuickItemCreationActionAnnotation {
  const _BlockQuickItemCreationActionAnnotation();
}

class _BlockQuickItemUpdateActionAnnotation {
  const _BlockQuickItemUpdateActionAnnotation();
}

// ******* Block QuickAction (END) *********************************************
