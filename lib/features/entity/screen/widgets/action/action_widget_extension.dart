import 'package:flutter/material.dart';
import 'package:flx_core_flutter/flx_core_flutter.dart';
import 'package:flx_nocode_flutter/core/access/access_policy_evaluator.dart';
import 'package:flx_nocode_flutter/features/entity/models/action.dart';
import 'package:flx_nocode_flutter/features/entity/models/entity.dart';
import 'package:flx_nocode_flutter/features/entity/screen/widgets/action/action.dart';
import 'package:flx_nocode_flutter/features/entity/screen/widgets/action/action_button_regular.dart';
import 'package:flx_nocode_flutter/features/entity/screen/widgets/action/action_visibility_wrapper.dart';
import 'package:flx_nocode_flutter/features/layout_form/models/layout_form.dart';

typedef JsonList = List<Map<String, dynamic>>;

// ------------------------------------------------------
//             EXTENSION ON LIST<ACTIOND>
// ------------------------------------------------------
extension ActionListWidgetExtension on List<ActionD> {
  List<Widget> buildButtonsSingleRow({
    required EntityCustom entity,
    required BuildContext context,
    required JsonMap data,
    required JsonList parentData,
    bool? bypassPermission,
    bool expanded = false,
    VoidCallback? onSuccessCallback,
  }) {
    final evalData = <String, dynamic>{
      ...data,
      if (parentData.isNotEmpty && !data.containsKey('parent'))
        'parent': parentData.last,
      if (parentData.isNotEmpty && !data.containsKey('parentData'))
        'parentData': parentData,
    };
    return where((action) => action.isVisibleFor(
          evalData,
          parentData: parentData,
          entity: entity,
          bypassPermission: bypassPermission,
        ))
        .map((e) => e.buttonSingle(
              entity,
              context,
              data,
              parentData,
              bypassPermission: bypassPermission,
              expanded: expanded,
              onSuccessCallback: onSuccessCallback,
            ))
        .toList();
  }

  /// Builds [ActionButtonItem] entries for View Detail from [ActionD] items,
  /// applying the exact same permission and rule checks as row actions.
  List<ActionButtonItem> buildDetailActionItems({
    required EntityCustom entity,
    required BuildContext context,
    required JsonMap data,
    required JsonList parentData,
    bool? bypassPermission,
    VoidCallback? onSuccessCallback,
  }) {
    final evalData = <String, dynamic>{
      ...data,
      if (parentData.isNotEmpty && !data.containsKey('parent'))
        'parent': parentData.last,
      if (parentData.isNotEmpty && !data.containsKey('parentData'))
        'parentData': parentData,
    };

    return where((action) => action.isVisibleFor(
          evalData,
          parentData: parentData,
          entity: entity,
          bypassPermission: bypassPermission,
        )).map((action) {
      final resolvedColor =
          action._parseColor(action.effectiveColor) ??
              Theme.of(context).primaryColor;
      final resolvedIcon = action.actionIcon(action) ?? Icons.bolt;
      return ActionButtonItem(
        color: resolvedColor,
        icon: resolvedIcon,
        label: action.name,
        onPressed: () => action.executeSingle(
          entity: entity,
          context: context,
          data: data,
          parentData: parentData,
          onSuccessCallback: onSuccessCallback,
        ),
      );
    }).toList();
  }

  /// Builds modal action bar widgets for [CardForm] View Detail dialogs from
  /// [ActionD] items, applying the same permission, rule, icon, and color
  /// resolution as row actions.
  List<Widget> buildDetailModalButtons({
    required EntityCustom entity,
    required BuildContext context,
    required JsonMap data,
    required JsonList parentData,
    bool? bypassPermission,
    VoidCallback? onSuccessCallback,
  }) {
    final evalData = <String, dynamic>{
      ...data,
      if (parentData.isNotEmpty && !data.containsKey('parent'))
        'parent': parentData.last,
      if (parentData.isNotEmpty && !data.containsKey('parentData'))
        'parentData': parentData,
    };

    return where((action) => action.isVisibleFor(
          evalData,
          parentData: parentData,
          entity: entity,
          bypassPermission: bypassPermission,
        )).map((action) {
      return action.buildDetailModalButton(
        entity: entity,
        context: context,
        data: data,
        parentData: parentData,
        onSuccessCallback: onSuccessCallback,
      );
    }).toList();
  }

  List<Widget> buildButtonsMultiple({
    required EntityCustom entity,
    required BuildContext context,
    required JsonList data,
    required JsonList parentData,
    bool? bypassPermission,
    VoidCallback? onSuccessCallback,
  }) {
    return where((action) => action.isVisibleForList(
          data,
          parentData: parentData,
          entity: entity,
          bypassPermission: bypassPermission,
        ))
        .map((e) => e.buttonMultiple(
              entity,
              context,
              data,
              parentData,
              bypassPermission: bypassPermission,
              onSuccessCallback: onSuccessCallback,
            ))
        .toList();
  }
}

// ------------------------------------------------------
//             EXTENSION ON ACTIOND (WIDGETS)
// ------------------------------------------------------
extension ActionWidgetExtension on ActionD {
  bool isVisibleFor(
    JsonMap data, {
    JsonList? parentData,
    EntityCustom? entity,
    bool? bypassPermission,
    AccessPolicyEvaluator? evaluator,
  }) {
    final activeEvaluator = evaluator ?? AccessPolicyEvaluator.instance;
    return activeEvaluator.canAccessAction(
      this,
      entity: entity,
      data: data,
      parentData: parentData,
      bypassPermission: bypassPermission,
    );
  }

  bool isVisibleForList(
    JsonList data, {
    JsonList? parentData,
    EntityCustom? entity,
    bool? bypassPermission,
    AccessPolicyEvaluator? evaluator,
  }) {
    if (data.isEmpty) {
      return isVisibleFor(
        {},
        parentData: parentData,
        entity: entity,
        bypassPermission: bypassPermission,
        evaluator: evaluator,
      );
    }
    return data.every((item) => isVisibleFor(
          item,
          parentData: parentData,
          entity: entity,
          bypassPermission: bypassPermission,
          evaluator: evaluator,
        ));
  }

  Widget buildButtonRegular({
    required BuildContext context,
    required EntityCustom entity,
    required JsonList parentData,
    required JsonMap filters,
    JsonMap? evalData,
    bool? bypassPermission,
    bool expanded = false,
    required VoidCallback onSuccess,
  }) {
    final button = ActionButtonRegular(
      actionD: this,
      entity: entity,
      parentData: parentData,
      filters: filters,
      evalData: evalData,
      onSuccess: onSuccess,
      bypassPermission: bypassPermission,
      expanded: expanded,
    );
    if (visibilityHttp != null) {
      return ActionVisibilityWrapper(
        action: this,
        data: filters,
        child: button,
      );
    }
    return button;
  }


  IconData? actionIcon(ActionD action) {
    if (action.icon != null) {
      return getIconByName(action.icon);
    }
    // We prioritize the named 'icon' property which uses a constant mapping.
    return null;
  }

  Color? _parseColor(String? colorStr) {
    if (colorStr == null || colorStr.isEmpty) return null;
    try {
      if (colorStr.startsWith('#')) {
        var hex = colorStr.replaceFirst('#', '');
        if (hex.length == 6) hex = 'FF$hex';
        return Color(int.parse('0x$hex'));
      }
      if (colorStr.startsWith('0x')) {
        return Color(int.parse(colorStr));
      }
      return Color(int.parse('0x$colorStr'));
    } catch (e) {
      debugPrint('Error parsing color: $colorStr');
      return null;
    }
  }

  Widget buttonSingle(
    EntityCustom entity,
    BuildContext context,
    JsonMap data,
    JsonList parentData, {
    bool? bypassPermission,
    bool expanded = false,
    VoidCallback? onSuccessCallback,
  }) {
    final button = LightButton(
      title: name,
      // Visibility & capability access are evaluated synchronously by
      // AccessPolicyEvaluator (avoiding legacy async Hive permission lookup).
      permission: null,
      iconColor: _parseColor(effectiveColor),
      onPressed: () => executeSingle(
        entity: entity,
        context: context,
        data: data,
        parentData: parentData,
        onSuccessCallback: onSuccessCallback,
      ),
      iconOverride: actionIcon(this),
      expanded: expanded,
    );
    if (visibilityHttp != null) {
      return ActionVisibilityWrapper(
        action: this,
        data: data,
        child: button,
      );
    }
    return button;
  }


  Widget buttonMultiple(
    EntityCustom entity,
    BuildContext context,
    JsonList data,
    JsonList parentData, {
    bool? bypassPermission,
    bool expanded = false,
    VoidCallback? onSuccessCallback,
  }) {
    const actionType = DataAction.print;

    final button = LightButton(
      title: name,
      // Visibility & capability access are evaluated synchronously by
      // AccessPolicyEvaluator (avoiding legacy async Hive permission lookup).
      permission: null,
      action: actionType,
      iconColor: _parseColor(effectiveColor),
      onPressed: () async {
        if (http == null && type != ActionType.showConfirmationDialog) {
          Toast(context).fail('No http data found');
          return;
        }

        await showConfirmDialog(
          context: context,
          action: actionType,
          label: name,
          confirmationMessageText: confirmMessage,
          onConfirm: (ctx) async {
            if (http != null) {
              await executeHttpMultiple(
                entity,
                ctx,
                data,
                onSuccessCallback: onSuccessCallback,
              );
            } else {
              await handleOnSuccessMultiple(
                entity: entity,
                context: ctx,
                responseData: null,
                data: data,
                onSuccessCallback: onSuccessCallback,
              );
            }
          },
        );
      },
      iconOverride: actionIcon(this),
      expanded: expanded,
    );
    if (visibilityHttp != null) {
      return ActionVisibilityWrapper(
        action: this,
        data: data.isNotEmpty ? data.first : {},
        child: button,
      );
    }
    return button;
  }

  /// Renders an individual [ActionD] button for the bottom action bar of a
  /// View Detail modal ([CardForm]), respecting `icon`, `color`, `variant`, and
  /// `visibilityHttp`.
  Widget buildDetailModalButton({
    required EntityCustom entity,
    required BuildContext context,
    required JsonMap data,
    required JsonList parentData,
    VoidCallback? onSuccessCallback,
  }) {
    final resolvedColor =
        _parseColor(effectiveColor) ?? Theme.of(context).primaryColor;
    final resolvedIcon = actionIcon(this);
    void onPressed() => executeSingle(
          entity: entity,
          context: context,
          data: data,
          parentData: parentData,
          onSuccessCallback: onSuccessCallback,
        );

    final Widget button;
    if (variant == 'light' || variant == 'tonal') {
      button = LightButton(
        title: name,
        permission: null,
        iconColor: resolvedColor,
        iconOverride: resolvedIcon,
        onPressed: onPressed,
      );
    } else if (variant == 'outlined') {
      final style = OutlinedButton.styleFrom(
        foregroundColor: resolvedColor,
        side: BorderSide(color: resolvedColor),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      );
      button = resolvedIcon != null
          ? OutlinedButton.icon(
              onPressed: onPressed,
              style: style,
              icon: Icon(resolvedIcon, size: 18),
              label: Text(name),
            )
          : OutlinedButton(
              onPressed: onPressed,
              style: style,
              child: Text(name),
            );
    } else {
      final style = ElevatedButton.styleFrom(
        backgroundColor: resolvedColor,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      );
      button = resolvedIcon != null
          ? ElevatedButton.icon(
              onPressed: onPressed,
              style: style,
              icon: Icon(resolvedIcon, size: 18),
              label: Text(name),
            )
          : ElevatedButton(
              onPressed: onPressed,
              style: style,
              child: Text(name),
            );
    }

    if (visibilityHttp != null) {
      return ActionVisibilityWrapper(
        action: this,
        data: data,
        child: button,
      );
    }
    return button;
  }
}
