import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:upgrade/controllers/api_controller.dart';
import 'package:upgrade/resources.dart';
import 'package:upgrade/strings.dart';
import 'package:upgrade/widgets/app_snack_bar.dart';

/// Bottom sheet where a student writes a note about the card they are looking
/// at and sends it to the team. The note shows up in the dashboard's
/// "Card reports" page.
Future<void> showReportCardSheet(int cardId) {
  return Get.bottomSheet(
    _ReportCardSheet(cardId: cardId),
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
  );
}

class _ReportCardSheet extends StatefulWidget {
  final int cardId;
  const _ReportCardSheet({required this.cardId});

  @override
  State<_ReportCardSheet> createState() => _ReportCardSheetState();
}

class _ReportCardSheetState extends State<_ReportCardSheet> {
  final TextEditingController _note = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _note.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    final ok = await ApiController.sendCardReport(widget.cardId, text);
    if (!mounted) return;
    if (ok) {
      Get.back();
      showSnackBarWidget(
        message: AppStrings.reportSent,
        color: AppColor.greenColor,
      );
    } else {
      setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Lift the sheet above the keyboard.
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        decoration: BoxDecoration(
          color: AppColor.surfaceColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColor.borderColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(Icons.flag_outlined, color: AppColor.greenColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      AppStrings.reportCard,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColor.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                AppStrings.reportCardHint,
                style: TextStyle(fontSize: 14, color: AppColor.textSecondary),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _note,
                autofocus: true,
                minLines: 3,
                maxLines: 5,
                maxLength: 1000,
                textInputAction: TextInputAction.newline,
                keyboardType: TextInputType.multiline,
                style: TextStyle(color: AppColor.textPrimary),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: AppStrings.reportNoteLabel,
                  hintStyle: TextStyle(color: AppColor.disabledColor),
                  filled: true,
                  fillColor: AppColor.scaffoldBackgroundColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppColor.borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppColor.borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppColor.greenColor, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed:
                      (_note.text.trim().isEmpty || _sending) ? null : _send,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.greenColor,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                        AppColor.greenColor.withOpacity(0.35),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _sending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          AppStrings.reportSend,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
