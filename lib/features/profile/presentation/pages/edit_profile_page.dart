import 'package:wayflo_mobile/features/authentication/presentation/widgets/auth_form_feedback.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_overlays.dart';
import 'package:wayflo_mobile/core/widgets/trimmed_input.dart';
import 'package:wayflo_mobile/core/utils/input_validation.dart';
import 'package:wayflo_mobile/core/network/wayflo_image_cache.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_flow_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_profile.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/profile/domain/models/user_account.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key, this.account});

  final UserAccount? account;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _apiErrors = <TextEditingController, String>{};
  final _fieldKeys = <TextEditingController, GlobalKey>{};
  String? _saveError;
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  bool _isLoading = false;
  bool _isSaving = false;
  bool _isUpdatingAvatar = false;
  String? _loadError;
  UserAccount? _account;

  @override
  void initState() {
    super.initState();
    if (widget.account != null) {
      _populateAccount(widget.account!);
    }
    // Always refresh from GET /api/v1/accounts/me. The passed account only
    // prevents an empty form while the latest server state is loading.
    _fetchAccount();
  }

  void _populateAccount(UserAccount acc) {
    _account = acc;
    _fullNameController.text = acc.fullName;
    _emailController.text = acc.email;
    _phoneController.text = acc.phoneNumber ?? '';
    _addressController.text = acc.address ?? '';
  }

  Future<bool> _fetchAccount({
    bool showLoading = true,
    bool preserveEdits = false,
  }) async {
    setState(() {
      _isLoading = showLoading;
      _loadError = null;
    });
    final res = await AppDependencies.getProfile();
    if (!mounted) return false;
    setState(() => _isLoading = false);

    if (res case Success(:final data)) {
      final avatarUrl = data.avatarUrl;
      if (preserveEdits && avatarUrl != null && avatarUrl.isNotEmpty) {
        await WayFloImageCache.evict(avatarUrl);
        if (!mounted) return false;
      }
      setState(() {
        if (preserveEdits) {
          _account = data;
        } else {
          _populateAccount(data);
        }
      });
      return true;
    } else if (res case ResultFailure(:final failure)) {
      setState(() => _loadError = failure.message);
      if (_account != null) {
        AppTopNotification.showError(context, failure.message);
      }
    }
    return false;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (_isSaving || _isUpdatingAvatar) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final name = normalizeName(_fullNameController.text);

    setState(() {
      _isSaving = true;
      _saveError = null;
    });

    final res = await AppDependencies.updateProfile(
      fullName: name,
      phoneNumber: _phoneController.text.trim(),
      address: _addressController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (res case Success(:final data)) {
      AppTopNotification.showSuccess(context, 'Đã cập nhật thông tin cá nhân.');
      Navigator.of(context).pop(data);
    } else if (res case ResultFailure(:final failure)) {
      final errors = AuthFormErrors.from(failure, {
        'fullName',
        'phone',
        'phoneNumber',
        'address',
      });
      setState(() {
        _saveError = errors.message;
        _apiErrors.clear();
        for (final entry in {
          'fullName': _fullNameController,
          'phone': _phoneController,
          'phoneNumber': _phoneController,
          'address': _addressController,
        }.entries) {
          if (errors.fields[entry.key] case final message?) {
            _apiErrors[entry.value] = message;
          }
        }
      });
      final first = _apiErrors.keys.firstOrNull;
      if (first != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final target = _fieldKeys[first]?.currentContext;
          if (target != null) {
            Scrollable.ensureVisible(
              target,
              alignment: .5,
              duration: const Duration(milliseconds: 200),
            );
          }
        });
      }
    }
  }

  Future<void> _pickAndUploadAvatar(ImageSource source) async {
    if (_isSaving || _isUpdatingAvatar) return;
    setState(() => _isUpdatingAvatar = true);
    try {
      final image = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (image == null || !mounted) return;

      final res = await AppDependencies.uploadAvatar(image.path);
      if (!mounted) return;

      if (res case Success()) {
        final refreshed = await _fetchAccount(
          showLoading: false,
          preserveEdits: true,
        );
        if (!mounted) return;
        if (refreshed) {
          AppTopNotification.showSuccess(context, 'Đã cập nhật ảnh đại diện.');
        }
      } else if (res case ResultFailure(:final failure)) {
        AppTopNotification.showError(context, failure.message);
      }
    } on Object {
      if (mounted) {
        AppTopNotification.showError(
          context,
          'Không thể chọn ảnh. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdatingAvatar = false);
    }
  }

  Future<void> _deleteAvatar() async {
    if (_isSaving || _isUpdatingAvatar) return;
    final confirmed = await confirmVisitorAction(
      context,
      title: 'Xóa ảnh đại diện?',
      message: 'Ảnh hiện tại sẽ được gỡ khỏi hồ sơ.',
      confirmLabel: 'Xóa ảnh',
      cancelLabel: 'Giữ ảnh',
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isUpdatingAvatar = true);
    final res = await AppDependencies.deleteAvatar();
    if (!mounted) return;

    if (res case Success()) {
      final refreshed = await _fetchAccount(
        showLoading: false,
        preserveEdits: true,
      );
      if (!mounted) return;
      if (refreshed) {
        AppTopNotification.showSuccess(context, 'Đã xóa ảnh đại diện.');
      }
    } else if (res case ResultFailure(:final failure)) {
      AppTopNotification.showError(context, failure.message);
    }
    if (mounted) setState(() => _isUpdatingAvatar = false);
  }

  void _handleChangeAvatar() {
    if (_isSaving || _isUpdatingAvatar) return;
    showWayFloGlassSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: WfDashRadius.all),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Ảnh đại diện',
                style: WayFloTypography.headline.copyWith(
                  color: WfDashColors.text,
                ),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: WfDashColors.primary,
                ),
                title: const Text('Chọn ảnh từ thư viện'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickAndUploadAvatar(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_camera_outlined,
                  color: WfDashColors.primary,
                ),
                title: const Text('Chụp ảnh mới'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickAndUploadAvatar(ImageSource.camera);
                },
              ),
              if (_account?.avatarUrl?.isNotEmpty ?? false)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: WfDashColors.danger,
                  ),
                  title: Text(
                    'Xóa ảnh hiện tại',
                    style: WayFloTypography.button.copyWith(
                      color: WfDashColors.danger,
                    ),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _deleteAvatar();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  String get _initials {
    final name = normalizeName(_fullNameController.text);
    if (name.isEmpty) return 'WF';
    final parts = name.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) => DashProfilePage(
    title: 'Thông tin cá nhân',
    bottom: _isLoading || (_loadError != null && _account == null)
        ? null
        : SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DashEntryButton(
                    'Lưu thay đổi',
                    loading: _isSaving,
                    onPressed: _isSaving || _isUpdatingAvatar
                        ? null
                        : _handleSave,
                  ),
                  const SizedBox(height: 8),
                  DashEntryButton(
                    'Hủy',
                    outlined: true,
                    onPressed: _isSaving || _isUpdatingAvatar
                        ? null
                        : () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ),
    child: _isLoading
        ? const Center(child: WayFloLoading(label: 'Đang tải hồ sơ…'))
        : _loadError != null && _account == null
        ? _ProfileLoadError(
            message: _loadError!,
            onRetry: () => _fetchAccount(showLoading: true),
          )
        : Form(
            key: _formKey,
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: DashProfileCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Stack(
                          children: [
                            DashProfileAvatar(
                              url: _account?.avatarUrl,
                              initials: _initials,
                              size: 94,
                              onEdit: _handleChangeAvatar,
                            ),
                            if (_isUpdatingAvatar)
                              const Positioned.fill(
                                child: Center(
                                  child: WayFloLoading(
                                    label: 'Đang tải hồ sơ…',
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TextButton(
                                onPressed: _isUpdatingAvatar
                                    ? null
                                    : _handleChangeAvatar,
                                child: const Text(
                                  'Đổi ảnh đại diện',
                                  style: WayFloTypography.button,
                                ),
                              ),
                              Text(
                                'Chọn ảnh từ thư viện hoặc máy ảnh',
                                style: WayFloTypography.caption.copyWith(
                                  color: WfDashColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      'Chỉnh sửa thông tin',
                      style: WayFloTypography.headline,
                    ),
                    const SizedBox(height: 20),
                    if (_saveError != null) ...[
                      AuthFormNotice(_saveError!),
                      const SizedBox(height: 16),
                    ],
                    _buildLabel('Họ và tên'),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: _fullNameController,
                      icon: Icons.person_outline_rounded,
                      hint: 'Nhập họ và tên',
                      textInputAction: TextInputAction.next,
                      validator: fullNameError,
                    ),
                    const SizedBox(height: 20),
                    _buildLabel('Email'),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: _emailController,
                      icon: Icons.mail_outline_rounded,
                      enabled: false,
                    ),
                    const SizedBox(height: 20),
                    _buildLabel('Số điện thoại'),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: _phoneController,
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      hint: 'Nhập số điện thoại',
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        final phone = value?.trim() ?? '';
                        if (phone.isEmpty) return null;
                        if (!isVietnamMobilePhone(phone)) {
                          return 'Nhập 10 chữ số, bắt đầu bằng 03, 05, 07, 08 hoặc 09.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    _buildLabel('Địa chỉ'),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: _addressController,
                      icon: Icons.location_on_outlined,
                      hint: 'Nhập địa chỉ',
                      textInputAction: TextInputAction.done,
                      validator: (v) => (v?.trim().length ?? 0) > 500
                          ? 'Địa chỉ không được quá 500 ký tự.'
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
  );

  Widget _buildLabel(String text) {
    return Text(text, style: WayFloTypography.body);
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required IconData icon,
    bool enabled = true,
    TextInputType keyboardType = TextInputType.text,
    String? hint,
    TextInputAction? textInputAction,
    FormFieldValidator<String>? validator,
    int maxLines = 1,
  }) {
    return TrimmedInput(
      child: TextFormField(
        key: _fieldKeys.putIfAbsent(controller, () => GlobalKey()),
        controller: controller,
        forceErrorText: _apiErrors[controller],
        onChanged: (_) => setState(() {
          _apiErrors.remove(controller);
          _saveError = null;
        }),
        autovalidateMode: AutovalidateMode.onUserInteraction,
        enabled: enabled && !_isSaving && !_isUpdatingAvatar,
        keyboardType: keyboardType,
        autocorrect: controller != _fullNameController,
        enableSuggestions: controller != _fullNameController,
        smartDashesType: controller == _fullNameController
            ? SmartDashesType.disabled
            : SmartDashesType.enabled,
        smartQuotesType: controller == _fullNameController
            ? SmartQuotesType.disabled
            : SmartQuotesType.enabled,
        textInputAction: textInputAction,
        validator: validator,
        maxLines: maxLines,
        style: WayFloTypography.body,
        decoration:
            dashEntryInput(
              hint: hint ?? '',
              icon: icon,
              suffix: enabled
                  ? null
                  : const Icon(Icons.lock_outline_rounded, size: 19),
            ).copyWith(
              fillColor: enabled ? WayFloTokens.bgPrimary : WfDashColors.tint50,
              disabledBorder: const OutlineInputBorder(
                borderRadius: WfDashRadius.all,
                borderSide: BorderSide(color: WfDashColors.cardBorder),
              ),
            ),
      ),
    );
  }
}

class _ProfileLoadError extends StatelessWidget {
  const _ProfileLoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 44,
              color: WfDashColors.textSecondary,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            DashEntryButton('Thử lại', outlined: true, onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}
