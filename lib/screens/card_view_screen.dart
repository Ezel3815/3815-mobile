import 'dart:math' as math;
import 'package:upgrade/strings.dart';

import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:get/get.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:upgrade/api.dart';
import 'package:upgrade/controllers/card_view_controller.dart';
import 'package:upgrade/entity/shape_creator_entity.dart';
import 'package:upgrade/resources.dart';
import 'package:upgrade/entity/model_data.dart';
import 'package:upgrade/widgets/app_image.dart';
import 'package:upgrade/widgets/model_3d_viewer.dart';
import 'package:upgrade/widgets/download_dialog.dart';
import 'package:upgrade/widgets/report_card_sheet.dart';

import 'document_screen.dart';

/// On tablets the card stays a readable column of this width, with larger
/// text, instead of tiny text floating in a huge empty screen.
const double _tabletContentWidth = 760;
const double _tabletTextScale = 1.3;

class CardViewScreen extends GetView<CardViewController> {
  const CardViewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final height = MediaQuery.sizeOf(context).height;

    final bool isTablet = width >= 600;
    // Width of the area the card content really lives in.
    final double areaWidth =
        isTablet ? math.min(width, _tabletContentWidth) : width;
    // Sideways padding that centres the content on wide screens while the
    // whole width still scrolls.
    final double hPad =
        20.0 + (isTablet ? math.max(0.0, (width - _tabletContentWidth) / 2) : 0.0);
    final double textScale = isTablet ? _tabletTextScale : 1.0;

    return Stack(
      children: [
        Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            color: AppColor.scaffoldBackgroundColor,
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            // Report button: the student writes a note about the card on screen
            // and it is sent to the dashboard so the team can fix the card.
            actions: [
              IconButton(
                tooltip: AppStrings.reportCard,
                icon: Icon(Icons.flag_outlined, color: AppColor.textSecondary),
                onPressed: () {
                  if (controller.cards.isEmpty) return;
                  final i = controller.pageViewIndex
                      .clamp(0, controller.cards.length - 1)
                      .toInt();
                  showReportCardSheet(controller.cards[i].id);
                },
              ),
            ],
            // Progress line: how far through the session you are.
            bottom: controller.isView
                ? null
                : PreferredSize(
                    preferredSize: const Size.fromHeight(30),
                    child: _StudyProgress(
                      controller: controller,
                      sidePadding: hPad,
                    ),
                  ),
          ),
          body: SafeArea(
            child: Obx(
              () => PageView.builder(
                itemBuilder: (context, index) {
                  return ValueListenableBuilder<bool>(
                    valueListenable: controller.scrollLocked,
                    builder: (context, locked, child) => SingleChildScrollView(
                    physics: locked ? const NeverScrollableScrollPhysics() : null,
                    padding: EdgeInsets.symmetric(
                        horizontal: hPad, vertical: 20),
                    child: child,
                  ),
                    child: Obx(
                      () => Column(
                        children: [
                          if (controller.cards[index].type == "OCCLUSION") ...[
                            HtmlWidget(
                              '''
  <div style="text-align:${controller.getFrontAlign()};" dir="${controller.isArabic(controller.getFrontText()) ? 'rtl' : 'ltr'}">
    ${controller.getFrontText().replaceAll('\n', '<br>')}
  </div>
  ''',
                              textStyle: TextStyle(
                                fontSize: controller.getFrontSize() * textScale,
                                color: AppColor.textPrimary,
                              ),
                            ),
                            if (controller.data.image.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              SizedBox(
                                width:
                                    controller.data.imageData.width * areaWidth,
                                height:
                                    controller.data.imageData.height * height,
                                child: Stack(
                                  children: [
                                    Positioned.fill(
                                      child: AppImage(
                                        image: controller.data.image,
                                      ),
                                    ),
                                    Stack(
                                      children: List.generate(
                                        controller.data.shapes.length,
                                        (index) {
                                          return Obx(() {
                                            final item =
                                                controller.data.shapes[index];
                                            return ShapesWidget(
                                              item: item,
                                              areaWidth: areaWidth,
                                              onTap: () => controller
                                                  .onTapOnShape(index),
                                            );
                                          });
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            if (controller.showAnswer) ...[
                              if (controller.getBackText().isNotEmpty) ...[
                                const SizedBox(height: 14),
                                Divider(
                                  height: 0,
                                  thickness: 1,
                                  color: AppColor.ink.withOpacity(0.08),
                                ),
                                const SizedBox(height: 14),
                                HtmlWidget(
                                  '''
  <div style="text-align:${controller.getBackAlign()};" dir="${controller.isArabic(controller.getBackText()) ? 'rtl' : 'ltr'}">
    ${controller.getBackText().replaceAll('\n', '<br>')}
  </div>
  ''',
                                  textStyle: TextStyle(
                                    fontSize:
                                        controller.getBackSize() * textScale,
                                    color: AppColor.textPrimary,
                                  ),
                                ),
                              ],
                              if (controller.getCommentText().isNotEmpty) ...[
                                const SizedBox(height: 14),
                                Divider(
                                  height: 0,
                                  thickness: 1,
                                  color: AppColor.ink.withOpacity(0.08),
                                ),
                                const SizedBox(height: 14),
                                HtmlWidget(
                                  '''
  <div style="text-align:${controller.getCommentAlign()};" dir="${controller.isArabic(controller.getCommentText()) ? 'rtl' : 'ltr'}">
    ${controller.getCommentText().replaceAll('\n', '<br>')}
  </div>
  ''',
                                  textStyle: TextStyle(
                                    fontSize:
                                        controller.getCommentSize() * textScale,
                                    color: AppColor.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 14),
                              ],
                            ],
                          ] else ...[
                            HtmlWidget(
                              '''
  <div style="text-align:${controller.getFrontAlign()};" dir="${controller.isArabic(controller.getFrontText()) ? 'rtl' : 'ltr'}">
    ${controller.getFrontText().replaceAll('\n', '<br>')}
  </div>
  ''',
                              textStyle: TextStyle(
                                fontSize: controller.getFrontSize() * textScale,
                                color: AppColor.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            if (controller.cards[index].modelUrlFront() != null)
                              Model3DViewer(
                                key: ValueKey('m3d-f-${controller.cards[index].id}'),
                                url: controller.cards[index].modelUrlFront()!,
                                onTouching: (v) => controller.scrollLocked.value = v,
                              )
                            else if (controller
                                    .cards[index].frontImageUrl.isNotEmpty &&
                                controller.cards[index].anyModelUrl() == null)
                              AspectRatio(
                                aspectRatio: 4 / 3,
                                child: AppImage(
                                  image: controller.cards[index].frontImageUrl,
                                  radius: 16,
                                ),
                              ),
                            if (controller.showAnswer) ...[
                              const SizedBox(height: 14),
                              Divider(
                                height: 0,
                                thickness: 1,
                                color: AppColor.ink.withOpacity(0.08),
                              ),
                              const SizedBox(height: 14),
                              HtmlWidget(
                                '''
  <div style="text-align:${controller.getBackAlign()};" dir="${controller.isArabic(controller.getBackText()) ? 'rtl' : 'ltr'}">
    ${controller.getBackText().replaceAll('\n', '<br>')}
  </div>
  ''',
                                textStyle: TextStyle(
                                  fontSize: controller.getBackSize() * textScale,
                                  color: AppColor.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 14),
                              if (controller.cards[index].modelUrlBack() != null)
                                Model3DViewer(
                                  key: ValueKey('m3d-b-${controller.cards[index].id}'),
                                  url: controller.cards[index].modelUrlBack()!,
                                  onTouching: (v) => controller.scrollLocked.value = v,
                                )
                              else if (controller
                                      .cards[index].backImageUrl.isNotEmpty &&
                                  controller.cards[index].anyModelUrl() == null)
                                AspectRatio(
                                  aspectRatio: 4 / 3,
                                  child: AppImage(
                                    image: controller.cards[index].backImageUrl,
                                    radius: 16,
                                  ),
                                ),
                            ],
                          ],
                          if (controller
                              .cards[index].documentTitle.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            InkWell(
                              onTap: () async {
                                if (await isFileValid(controller
                                    .cards[index].documentUrl)) {
                                  final dir =
                                  await getApplicationDocumentsDirectory();
                                  final fileName = controller
                                      .cards[index].documentUrl
                                      .split("/")
                                      .last;
                                  final filePath =
                                      "${dir.path}/$fileName";
                                  OpenFilex.open(filePath);
                                } else {
                                  Get.dialog(DownloadDialog(
                                      file: "${Api.imageUrl}/${controller
                                          .cards[index].documentUrl}"));
                                }
                              },
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppColor.surfaceColor,
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.06),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: RichText(
                                  text: TextSpan(
                                    children: [
                                      TextSpan(
                                        text: AppStrings.attachedFile,
                                        style: TextStyle(
                                          color: AppColor.textSecondary,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                        ),
                                      ),
                                      TextSpan(
                                        text: controller.cards[index].documentTitle,
                                        style: TextStyle(
                                          color: AppColor.greenColor,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],
                          const Divider(
                            height: 0,
                            color: Colors.transparent,
                          ),
                        ],
                      ),
                    ),
                  );
                },
                itemCount: controller.cards.length,
                onPageChanged: controller.onChangePageViewIndex,
                physics: const NeverScrollableScrollPhysics(),
                controller: controller.pageController,
              ),
            ),
          ),
          bottomNavigationBar: Obx(
            () {
              if (controller.isView) {
                return InkWell(
                  onTap: controller.toggleAnswer,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColor.greenColor,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(24),
                        topRight: Radius.circular(24),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          controller.showAnswer ? AppStrings.hideAnswer : AppStrings.showAnswer,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              } else {
                if (controller.showAnswer) {
                  return Container(
                    decoration: BoxDecoration(
                      color: AppColor.scaffoldBackgroundColor,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (controller.cards[controller.pageViewIndex].type ==
                            "OCCLUSION") ...[
                          const SizedBox(height: 10),
                          InkWell(
                            onTap: controller.changeToggleMask,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColor.greenColor,
                                  width: 1.2,
                                ),
                                color: AppColor.surfaceColor,
                              ),
                              child: Text(
                                AppStrings.toggleMask,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: AppColor.greenColor,
                                ),
                              ),
                            ),
                          ),
                        ],
                        Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                                maxWidth: isTablet ? _tabletContentWidth : width),
                            child: Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(14, 14, 14, 18),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  Expanded(
                                    child: _GradeButton(
                                      label: AppStrings.again,
                                      color: const Color(0xFFE4574C),
                                      textColor: Colors.white,
                                      onTap: () => controller
                                          .onTapOnStatusButton("AGAIN"),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _GradeButton(
                                      label: AppStrings.hard,
                                      color: const Color(0xFFE8A33D),
                                      textColor: Colors.white,
                                      onTap: () => controller
                                          .onTapOnStatusButton("HARD"),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _GradeButton(
                                      label: AppStrings.good,
                                      color: AppColor.greenColor,
                                      textColor: Colors.white,
                                      onTap: () => controller
                                          .onTapOnStatusButton("GOOD"),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _GradeButton(
                                      label: AppStrings.easy,
                                      color: AppColor.lightGreenColor,
                                      textColor: AppColor.textPrimary,
                                      onTap: () => controller
                                          .onTapOnStatusButton("EASY"),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                } else {
                  return InkWell(
                    onTap: controller.toggleAnswer,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColor.greenColor,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(24),
                          topRight: Radius.circular(24),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            controller.showAnswer
                                ? AppStrings.hideAnswer
                                : AppStrings.showAnswer,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
              }
            },
          ),
        ),
        Obx(() => controller.preparing.value
            ? Positioned.fill(
                child: Container(
                  color: AppColor.scaffoldBackgroundColor,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: AppColor.greenColor),
                        const SizedBox(height: 14),
                        Text(
                          '${AppStrings.model3dPreparing} ${controller.prepDone.value}/${controller.prepTotal.value}',
                          style: TextStyle(color: AppColor.textSecondary, decoration: TextDecoration.none, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : const SizedBox.shrink()),
      ],
    );
  }
}

/// A thin line under the top bar showing how far through the session you
/// are, with "3 / 12" and how many cards are left.
class _StudyProgress extends StatelessWidget {
  final CardViewController controller;
  final double sidePadding;
  const _StudyProgress({required this.controller, required this.sidePadding});

  @override
  Widget build(BuildContext context) {
    final pc = controller.pageController;
    return AnimatedBuilder(
      // Rebuilds whenever the pager moves to another card.
      animation: pc,
      builder: (context, _) {
        final total = controller.cards.length;
        if (total == 0) return const SizedBox.shrink();

        int index = controller.pageViewIndex;
        if (pc.hasClients) {
          final page = pc.page;
          if (page != null) index = page.round();
        }
        index = math.max(0, math.min(index, total - 1));
        final left = total - index - 1;

        return Padding(
          padding: EdgeInsets.fromLTRB(sidePadding, 0, sidePadding, 8),
          child: Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: index / total,
                    minHeight: 7,
                    backgroundColor: AppColor.lightGreenColor,
                    valueColor:
                        AlwaysStoppedAnimation(AppColor.greenColor),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${index + 1} / $total',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColor.textPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                left == 0 ? AppStrings.lastCard : AppStrings.remaining(left),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColor.textSecondary,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GradeButton extends StatelessWidget {
  final String label;
  final Color color;
  final Color textColor;
  final VoidCallback onTap;

  const _GradeButton({
    required this.label,
    required this.color,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: textColor,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ShapesWidget extends StatefulWidget {
  final ShapeCreatorShapesEntity item;
  final void Function()? onTap;

  /// Width the positions/sizes are measured against. Defaults to the
  /// screen width (as before); the card viewer passes the width of its
  /// content column on tablets.
  final double? areaWidth;

  const ShapesWidget({
    super.key,
    required this.item,
    this.onTap,
    this.areaWidth,
  });

  @override
  State<ShapesWidget> createState() => _ShapesWidgetState();
}

class _ShapesWidgetState extends State<ShapesWidget> {
  @override
  Widget build(BuildContext context) {
    final width = widget.areaWidth ?? MediaQuery.sizeOf(context).width;
    final height = MediaQuery.sizeOf(context).height;

    final color = widget.item.type == "Rectangle"
        ? Colors.blue
        : widget.item.type == "Circle"
            ? Colors.red
            : Colors.greenAccent;

    return PositionedDirectional(
      start: widget.item.position.x * width,
      top: widget.item.position.y * height,
      child: InkWell(
        highlightColor: Colors.transparent,
        splashColor: Colors.transparent,
        onTap: widget.onTap,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 300),
          opacity: widget.item.isShow ? 1 : 0,
          child: Container(
            width: widget.item.width * width,
            height: widget.item.height * height,
            decoration: BoxDecoration(
              color: color,
              shape: widget.item.type == "Circle"
                  ? BoxShape.circle
                  : BoxShape.rectangle,
              border: Border.all(
                color: color,
                width: 1.5,
              ),
            ),
            child: widget.item.type == "TextBox"
                ? TextFormField(
                    expands: false,
                    readOnly: true,
                    enabled: false,
                    style: TextStyle(
                      color: AppColor.ink,
                    ),
                    onTapOutside: (event) => FocusScope.of(context).unfocus(),
                    controller: TextEditingController(text: widget.item.text),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      filled: true,
                      fillColor: color,
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
