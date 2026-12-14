import 'dart:async';
import 'package:flx_core_flutter/flx_core_flutter.dart';
import 'package:flx_nocode_flutter/features/entity/models/action.dart';
import 'package:flx_nocode_flutter/features/entity/models/entity.dart';
import 'package:flx_nocode_flutter/features/entity/screen/widgets/action/action_widget_extension.dart';

import 'package:flx_nocode_flutter/features/layout_form/domain/extensions/layout_form_extensions.dart';
import 'package:flx_nocode_flutter/features/layout_form/domain/popup_size_resolver.dart';
import 'package:flx_nocode_flutter/features/layout_form/models/layout_form.dart';
import 'package:flx_nocode_flutter/src/app/bloc/entity/entity_controller.dart';
import 'package:flx_nocode_flutter/features/entity/screen/widgets/enitty_create_form/enitty_create_form.dart';
import 'package:flx_nocode_flutter/src/app/view/page/entity_create/widgets/entity_create_layouts.dart';

import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import 'package:flx_nocode_flutter/features/layout_form/screen/controllers/create_page_controller.dart';
import 'package:flx_nocode_flutter/features/layout_form/screen/widgets/multi_form_widget.dart';
import 'package:get/get.dart';

class CreateForm extends StatelessWidget {
  const CreateForm({
    super.key,
    required this.data,
    required this.entity,
    required this.onSuccess,
    required this.embedded,
    required this.autoBackWhenSuccess,
    this.filters = const {},
    required this.noHeader,
    required this.layoutForm,
    required this.parentData,
    this.popup = false,
    this.width,
    this.showSubmitButton,
  });

  final Map<String, dynamic>? data;
  final List<Map<String, dynamic>> parentData;
  final EntityCustom entity;
  final FutureOr<void> Function(Map<String, dynamic>? data) onSuccess;
  final Map<String, dynamic> filters;
  final bool embedded;
  final bool autoBackWhenSuccess;
  final bool noHeader;
  final LayoutForm layoutForm;
  final bool popup;
  final Object? width;
  final bool? showSubmitButton;

  @override
  Widget build(BuildContext context) {
    final entityCtrl =
        Get.find<EntityController>(tag: 'entity_ctrl_${layoutForm.id}');

    return GetBuilder<CreatePageController>(
      tag: 'create_page_${layoutForm.id}',
      builder: (controller) {
        final theme = Theme.of(context);
        final coreEntity = entity.coreEntity;

        // Use standard Worker or ever for state changes in GetX if needed,
        // but here we can use Obx for UI updates and a simple callback for success.
        return Obx(() {
          final state = entityCtrl.state;
          state.maybeWhen(
            success: (data) {
              // Note: We need to ensure this only runs once per success.
              // In Bloc, listener handles this. In GetX, we might need a more robust way
              // if we use Obx. However, for a quick refactor:
              WidgetsBinding.instance.addPostFrameCallback((_) async {
                if (entityCtrl.state is Success) {
                  if (autoBackWhenSuccess && context.mounted) {
                    Navigator.pop(context, true);
                  }

                  await onSuccess(data);

                  if (!autoBackWhenSuccess && context.mounted) {
                    Toast(context).dataChanged(controller.action, coreEntity);

                    // Avoid clearing form for Export or Filter layouts as users may want to tweak and rerun
                    final isExport = controller.layoutForm.id
                            .toLowerCase()
                            .contains('export') ||
                        controller.layoutForm.label
                            .toLowerCase()
                            .contains('export');
                    final isFilter = controller.layoutForm.id
                        .toLowerCase()
                        .contains('filter');

                    if (!isExport && !isFilter) {
                      controller.clearForm();
                    }
                  }

                  entityCtrl.reset();
                }
              });
            },
            error: (error) => WidgetsBinding.instance.addPostFrameCallback((_) {
              Toast(context).fail(error);
            }),
            orElse: () {},
          );

          final isPopup = popup || layoutForm.popup;
          final resolvedPopupWidth = isPopup
              ? PopupSizeResolver.resolve(
                  layoutForm: layoutForm,
                  viewportWidth: MediaQuery.of(context).size.width,
                  actionWidth: width,
                  formWidth: layoutForm.width,
                )
              : null;
          return isPopup
              ? Form(
                  key: controller.formKey,
                  child: CardForm(
                    popup: true,
                    width: resolvedPopupWidth,
                    title: controller.title,
                    icon: layoutForm.isHome ? Icons.home : Icons.edit_note,
                    actions: _buildPopupActions(context, controller, entityCtrl),
                    child: _buildFormContent(controller),
                  ),
                )
              : (noHeader
                  ? EntityCreateEmbeddedLayout(
                      formKey: controller.formKey,
                      form: _buildFormContent(controller),
                      submitButton:
                          _buildButtonSubmit(context, controller, entityCtrl),
                      showSubmitButton:
                          showSubmitButton ?? layoutForm.showSubmitButton,
                    )
                  : EntityCreatePanelLayout(
                      embedded: embedded,
                      theme: theme,
                      formKey: controller.formKey,
                      form: _buildFormContent(controller),
                      submitButton:
                          _buildButtonSubmit(context, controller, entityCtrl),
                      showSubmitButton:
                          showSubmitButton ?? layoutForm.showSubmitButton,
                      coreEntity: coreEntity,
                      title: controller.title,
                      action: layoutForm.isHome
                          ? DataAction.reprocess
                          : controller.action,
                      suffixText: controller.headerSuffix,
                      width: width is num ? (width as num).toDouble() : null,
                    ));
        });
      },
    );
  }

  Future<void> _refreshAfterChildSuccess(CreatePageController controller) async {
    await controller.reloadData();
    // Read-only detail pages must also notify the list that opened them.
    if (!(showSubmitButton ?? layoutForm.showSubmitButton)) {
      await onSuccess(Map<String, dynamic>.from(controller.initialData));
    }
  }

  Widget _buildFormContent(CreatePageController controller) {
    if (layoutForm.multiForms.isNotEmpty) {
      return Obx(() => MultiFormWidget(
            page: controller.currentPage.value,
            titles: layoutForm.multiForms.map((e) => e.label).toList(),
            children: List.generate(layoutForm.multiForms.length, (index) {
              final stepForm = layoutForm.multiForms[index];
              return Form(
                key: controller.stepFormKeys[index],
                child: EntityCreateForm(
                  key: ValueKey('step_$index'),
                  parentData: parentData,
                  layoutForm: stepForm,
                  entity: entity,
                  dataAction: controller.action,
                  controllers: controller.controllers,
                  initialData: {
                    ...controller.initialData,
                    'rootLayoutFormId': layoutForm.id,
                    '_on_success_callback': () {
                      _refreshAfterChildSuccess(controller);
                    },
                  },
                ),
              );
            }),
          ));
    }

    return Obx(() => EntityCreateForm(
          key: ValueKey(controller.formVersion.value),
          parentData: parentData,
          layoutForm: layoutForm,
          entity: entity,
          dataAction: controller.action,
          controllers: controller.controllers,
          initialData: {
            ...controller.initialData,
            'rootLayoutFormId': layoutForm.id,
            '_on_success_callback': () {
              _refreshAfterChildSuccess(controller);
            },
          },
        ));
  }

  List<Widget> _buildPopupActions(
    BuildContext context,
    CreatePageController controller,
    EntityController entityCtrl,
  ) {
    final detailButtons = entity.actions.detailActions().buildDetailModalButtons(
      entity: entity,
      context: context,
      data: data ?? const {},
      parentData: parentData,
      onSuccessCallback: () => onSuccess(null),
    );

    final showSubmit = showSubmitButton ?? layoutForm.showSubmitButton;
    final items = <Widget>[
      ...detailButtons,
      if (showSubmit) ...[
        Button.action(
          permission: null,
          isSecondary: true,
          onPressed: () => Navigator.pop(context),
          action: DataAction.cancel,
        ),
        _buildButtonSubmit(context, controller, entityCtrl),
      ],
    ];

    if (items.isEmpty) return const [];
    return [
      Flexible(
        child: Wrap(
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: items,
        ),
      ),
    ];
  }

  List<Widget> _buildButtonActions(
      BuildContext context, CreatePageController controller) {
    final actions = <Widget>[];
    final buttons = layoutForm.buttons;
    for (final button in buttons) {
      actions.add(
        Button.string(
          permission: null,
          onPressed: () => controller.executeAction(
              context, button.method, button.url, button.label),
          action: button.label,
          isInProgress: false,
        ),
      );
    }
    return actions;
  }

  Widget _buildButtonSubmit(BuildContext context,
      CreatePageController controller, EntityController entityCtrl) {
    return Obx(() {
      final state = entityCtrl.state;
      final inProgress =
          state.maybeWhen(loading: () => true, orElse: () => false);

      if (!(showSubmitButton ?? layoutForm.showSubmitButton)) {
        return const SizedBox.shrink();
      }

      final submitLabel = layoutForm.submitWorkflow?.submitLabel;

      if (layoutForm.multiForms.isNotEmpty) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (controller.currentPage.value > 0)
              Button.string(
                permission: null,
                isInProgress: false,
                action: 'Back',
                isSecondary: true,
                onPressed: controller.prevStep,
              ),
            const Gap(10),
            if (controller.currentPage.value < layoutForm.multiForms.length - 1)
              Button.string(
                permission: null,
                isInProgress: false,
                action: 'Next',
                onPressed: controller.nextStep,
              )
            else
              Button.action(
                permission: null,
                isInProgress: inProgress,
                onPressed: () => controller.submit(context),
                label: submitLabel,
                action: layoutForm.isHome
                    ? DataAction.reprocess
                    : controller.action,
              ),
          ],
        );
      }

      if (layoutForm.buttons.isNotEmpty) {
        return Row(
          children: _buildButtonActions(context, controller),
        );
      }

      return Button.action(
        permission: null,
        isInProgress: inProgress,
        onPressed: () => controller.submit(context),
        label: submitLabel,
        action: layoutForm.isHome ? DataAction.reprocess : controller.action,
      );
    });
  }
}
