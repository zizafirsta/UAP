import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/values/app_strings.dart';
import '../../../data/models/todo_model.dart';
import '../../../data/providers/todo_provider.dart';
import '../controllers/todo_controller.dart';

class TodoFormController extends GetxController {
  final TodoProvider _todoProvider = Get.find();

  final titleController = TextEditingController();
  final descriptionController = TextEditingController();

  final formKey = GlobalKey<FormState>();
  final isLoading = false.obs;

  TodoModel? todo;

  final selectedTime = Rxn<TimeOfDay>();
  final selectedDate = Rxn<DateTime>();

  bool get isEditing => todo != null;

  @override
  void onInit() {
    super.onInit();
    todo = Get.arguments as TodoModel?;
    if (todo != null) {
      titleController.text = todo!.title;
      descriptionController.text = todo!.description;
    }
  }

  @override
  void onClose() {
    titleController.dispose();
    descriptionController.dispose();
    super.onClose();
  }

  String? validateTitle(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.pleaseEnterTodoTitle;
    }
    return null;
  }

  Future<void> submitForm() async {
    if (!formKey.currentState!.validate()) return;

    isLoading.value = true;

    final trimmedTitle = titleController.text.trim();
    final trimmedDescription = descriptionController.text.trim();

    try {
      String message;

      if (isEditing) {
        final updated = todo!.copyWith(
          title: trimmedTitle,
          description: trimmedDescription,
        );

        await _todoProvider.updateTodo(updated);
        message = AppStrings.todoUpdatedSuccess;
      } else {
        final newTodo = TodoModel(
          id: _todoProvider.generateId(),
          title: trimmedTitle,
          description: trimmedDescription,
          isCompleted: false,
          createdAt: DateTime.now(),
        );

        await _todoProvider.addTodo(newTodo);
        message = AppStrings.todoAddedSuccess;
      }

      try {
        final todoController = Get.find<TodoController>();
        // ignore: unawaited_futures
        todoController.loadTodos();
      } catch (_) {}

      Get.back(result: message);
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to save task: $e',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> pickTime(BuildContext context) async {
    final t = await showTimePicker(
      context: context,
      initialTime: selectedTime.value ?? TimeOfDay.now(),
    );
    if (t != null) selectedTime.value = t;
  }

  Future<void> pickDate(BuildContext context) async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: selectedDate.value ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5),
    );
    if (d != null) selectedDate.value = d;
  }
}

class TodoFormView extends StatelessWidget {
  TodoFormView({super.key});

  final controller = Get.put(TodoFormController());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GestureDetector(
        onTap: () => Get.back(),
        child: Container(
          color: Colors.black54,
          alignment: Alignment.center,
          child: GestureDetector(
            onTap: () {}, // absorb taps inside the card
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                margin: const EdgeInsets.all(24),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 18,
                  ),
                  child: Form(
                    key: controller.formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Title row with back, title, icons
                        Row(
                          children: [
                            IconButton(
                              onPressed: () => Get.back(),
                              icon: const Icon(Icons.arrow_back),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                controller.isEditing ? 'Edit Services' : 'Add Services',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleLarge,
                              ),
                            ),
                            IconButton(
                              onPressed: () => controller.pickTime(context),
                              icon: const Icon(Icons.access_time),
                            ),
                            IconButton(
                              onPressed: () => controller.pickDate(context),
                              icon: const Icon(Icons.calendar_month),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // show selected date/time if any
                        Obx(() {
                          final t = controller.selectedTime.value;
                          final d = controller.selectedDate.value;
                          if (t == null && d == null) return const SizedBox.shrink();
                          String text = '';
                          if (d != null) {
                            text += '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
                          }
                          if (t != null) {
                            if (text.isNotEmpty) text += ' • ';
                            text += '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
                          }
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: Text(
                              text,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall,
                            ),
                          );
                        }),

                        // Mesin field (plain input)
                        Obx(
                          () => TextFormField(
                            controller: controller.titleController,
                            decoration: InputDecoration(
                              labelText: 'Mesin',
                              hintText: 'Ketik jenis mesin atau layanan...',
                              prefixIcon: const Icon(Icons.local_laundry_service),
                              border: const OutlineInputBorder(),
                            ),
                            textInputAction: TextInputAction.next,
                            validator: controller.validateTitle,
                            enabled: !controller.isLoading.value,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Detail field
                        Obx(
                          () => TextFormField(
                            controller: controller.descriptionController,
                            decoration: const InputDecoration(
                              labelText: 'Detail...',
                              alignLabelWithHint: true,
                              border: OutlineInputBorder(),
                            ),
                            maxLines: 5,
                            minLines: 3,
                            textInputAction: TextInputAction.newline,
                            enabled: !controller.isLoading.value,
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Save button
                        Obx(
                          () => SizedBox(
                            height: 48,
                            child: FilledButton(
                              onPressed: controller.isLoading.value
                                  ? null
                                  : controller.submitForm,
                              style: FilledButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: controller.isLoading.value
                                  ? SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: theme.colorScheme.onPrimary,
                                      ),
                                    )
                                  : const Text('Simpan'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
