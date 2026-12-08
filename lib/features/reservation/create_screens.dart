import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/app_bars.dart';
import '../../core/widgets/app_svg.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_fields.dart';
import '../../core/widgets/page_background.dart';
import '../../data/models/reservation.dart';
import '../auth/auth_controller.dart';
import 'reservation_controller.dart';
import 'widgets.dart';

Future<String?> pickPdf(BuildContext context) async {
  try {
    final files =
        await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
    if (files.isEmpty) return null;
    return files.first.name;
  } catch (e) {
    if (context.mounted) showSnack(context, 'Gagal memilih berkas: $e');
    return null;
  }
}

DateTime _combine(DateTime day, TimeOfDay t) =>
    DateTime(day.year, day.month, day.day, t.hour, t.minute);

String _hm(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')}';

// ============================================================ Kategori

class CreateCategoryScreen extends StatelessWidget {
  const CreateCategoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget item(String icon, String title, String desc, String route) =>
        AppCard(
          onTap: () => context.push(route),
          child: SizedBox(
            height: 70,
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.blueTint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: AppSvg(icon, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppText.semi(15, Colors.black)),
                      const SizedBox(height: 2),
                      Text(desc, style: AppText.regular(12, AppColors.text500)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const AppSvg('ic_chevron_gray', size: 18),
              ],
            ),
          ),
        );

    return PageBackground(
      bottomDecor: 'bg_bottom_kategori',
      bottomDecorHeight: 341,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            BackTopBar(
              title: 'Buat Reservasi',
              onBack: () => context.go('/reservasi'),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text('Kategori Reservasi', style: AppText.semi(18, Colors.black)),
                  const SizedBox(height: 16),
                  Text('Pilih jenis fasilitas yang ingin kamu pesan.',
                      style: AppText.regular(13, AppColors.text500)),
                  const SizedBox(height: 16),
                  item('ic_kat_ruangan', 'Ruangan',
                      'Ruang kelas, aula/auditorium, dan meeting room. Meeting room mendukung perekaman & ringkasan rapat.',
                      '/form/ruangan'),
                  const SizedBox(height: 16),
                  item('ic_kat_kendaraan', 'Kendaraan',
                      'Peminjaman kendaraan kampus untuk kegiatan mahasiswa.',
                      '/form/kendaraan'),
                  const SizedBox(height: 16),
                  item('ic_kat_gor', 'GOR',
                      'Lapangan olahraga untuk kegiatan organisasi atau latihan.',
                      '/form/gor'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================ Ruangan 1

/// Data yang dibawa antar langkah form ruangan.
class RoomDraft {
  RoomDraft({
    required this.roomType,
    required this.building,
    required this.floor,
    required this.date,
    required this.start,
    required this.end,
  });

  final String roomType;
  final String building;
  final String floor;
  final DateTime date;
  final TimeOfDay start;
  final TimeOfDay end;

  DateTime get startAt => _combine(date, start);
  DateTime get endAt => _combine(date, end);
}

class RoomStep1Screen extends StatefulWidget {
  const RoomStep1Screen({super.key});

  @override
  State<RoomStep1Screen> createState() => _RoomStep1ScreenState();
}

class _RoomStep1ScreenState extends State<RoomStep1Screen> {
  String _type = 'Meeting Room';
  String _building = 'Gedung H';
  String _floor = '5';
  DateTime _date = DateTime.now();
  TimeOfDay _start = const TimeOfDay(hour: 10, minute: 20);
  TimeOfDay _end = const TimeOfDay(hour: 12, minute: 0);

  static const _types = ['Ruang Kelas', 'Aula', 'Meeting Room'];

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 90)),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _pickTime(bool start) async {
    final t = await showTimePicker(
      context: context,
      initialTime: start ? _start : _end,
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t != null) setState(() => start ? _start = t : _end = t);
  }

  void _next() {
    final draft = RoomDraft(
      roomType: _type,
      building: _building,
      floor: _floor,
      date: _date,
      start: _start,
      end: _end,
    );
    if (!draft.endAt.isAfter(draft.startAt)) {
      showSnack(context, 'Jam selesai harus setelah jam mulai.');
      return;
    }
    context.push('/form/ruangan/pilih', extra: draft);
  }

  @override
  Widget build(BuildContext context) {
    final rules = [
      'Pengguna hanya dapat meminjam meja 1 kali dalam 1 hari.',
      AppConfig.penaltyEnabled
          ? 'Jika tidak hadir dalam 1 jam dari waktu reservasi, maka reservasi akan hangus dan anda terkena penalti.'
          : 'Jika tidak hadir dalam 1 jam dari waktu reservasi, maka reservasi akan hangus.',
      'Dilarang membawa makanan berbau menyengat yang dapat mengganggu pengunjung lainnya.',
      if (AppConfig.penaltyEnabled)
        'Pengguna yang tidak menaati aturan akan dikenakan penalti selama 1 minggu.',
    ];

    return Scaffold(
      body: PageBackground(
        bottomDecor: 'bg_bottom_form',
        child: SafeArea(
          child: Column(
            children: [
              const BackTopBar(title: 'Reservasi Ruangan'),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const StepIndicator(current: 1),
                    const SizedBox(height: 16),
                    Text('JENIS RUANGAN', style: AppText.fieldLabel()),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final t in _types)
                          ChoiceChipPill(
                            label: t,
                            selected: _type == t,
                            filledWhenSelected: true,
                            onTap: () => setState(() => _type = t),
                          ),
                      ],
                    ),
                    if (_type == 'Meeting Room') ...[
                      const SizedBox(height: 8),
                      InfoBox(
                        radius: 8,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        child: Row(
                          children: [
                            const AppSvg('ic_info', size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Meeting room mendukung perekaman & ringkasan rapat otomatis.',
                                style: AppText.regular(11, AppColors.navy),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: LabeledField(
                            label: 'GEDUNG',
                            child: TapField(
                              text: _building,
                              trailingIcon: 'ic_chevron_down',
                              onTap: () async {
                                final v = await pickOption(context,
                                    title: 'Pilih gedung',
                                    options: const [
                                      'Gedung D',
                                      'Gedung E',
                                      'Gedung H'
                                    ],
                                    selected: _building);
                                if (v != null) setState(() => _building = v);
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: LabeledField(
                            label: 'LANTAI',
                            child: TapField(
                              text: _floor,
                              trailingIcon: 'ic_chevron_down',
                              onTap: () async {
                                final v = await pickOption(context,
                                    title: 'Pilih lantai',
                                    options: const ['1', '2', '3', '4', '5', '6', '7'],
                                    selected: _floor);
                                if (v != null) setState(() => _floor = v);
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    LabeledField(
                      label: 'TANGGAL RESERVASI',
                      child: TapField(
                        text: Fmt.dateSlash(_date),
                        trailingIcon: 'ic_calendar',
                        onTap: _pickDate,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: LabeledField(
                            label: 'JAM MULAI',
                            child: TapField(
                              text: _hm(_start),
                              trailingIcon: 'ic_clock_field',
                              onTap: () => _pickTime(true),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: LabeledField(
                            label: 'JAM SELESAI',
                            child: TapField(
                              text: _hm(_end),
                              trailingIcon: 'ic_clock_field',
                              onTap: () => _pickTime(false),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.fromLTRB(10.5, 13.5, 10.5, 14),
                      decoration: BoxDecoration(
                        color: AppColors.blueTint,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const AppSvg('ic_info_shield', size: 20),
                              const SizedBox(width: 7),
                              Text('Peraturan Reservasi',
                                  style: AppText.style(14,
                                      weight: FontWeight.w600,
                                      color: Colors.black,
                                      letterSpacing: 0.28)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          for (var i = 0; i < rules.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(left: 4),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: 14,
                                    child: Text('${i + 1}.',
                                        style: AppText.style(10.5,
                                            color: Colors.black, height: 1.67)),
                                  ),
                                  Expanded(
                                    child: Text(
                                      rules[i],
                                      textAlign: TextAlign.justify,
                                      style: AppText.style(10.5,
                                          color: Colors.black, height: 1.67),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              BottomActionBar(
                child: AppButton(label: 'Lanjut Pilih Ruang', onPressed: _next),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================ Ruangan 2

enum _RoomState { available, used, outOfFilter }

class _Room {
  const _Room(this.code, this.kind, this.used);
  final String code;
  final String kind; // Meeting / Kelas / Aula
  final bool used;
}

class RoomStep2Screen extends StatefulWidget {
  const RoomStep2Screen({super.key, required this.draft});

  final RoomDraft draft;

  @override
  State<RoomStep2Screen> createState() => _RoomStep2ScreenState();
}

class _RoomStep2ScreenState extends State<RoomStep2Screen> {
  String? _selected;
  String? _letter;

  // Pola denah mengikuti Figma (contoh data).
  static const _pattern = [
    ('Meeting', false), ('Meeting', true), ('Meeting', false), ('Meeting', true),
    ('Kelas', false), ('Kelas', false), ('Meeting', false), ('Kelas', false),
    ('Kelas', false), ('Meeting', false), ('Kelas', true), ('Aula', false),
    ('Aula', false), ('Meeting', false),
  ];

  String get _kindFilter => switch (widget.draft.roomType) {
        'Ruang Kelas' => 'Kelas',
        'Aula' => 'Aula',
        _ => 'Meeting',
      };

  List<_Room> get _rooms {
    final prefix =
        '${widget.draft.building.replaceAll('Gedung ', '')}.${widget.draft.floor}';
    return [
      for (var i = 0; i < _pattern.length; i++)
        _Room('$prefix.${i + 1}', _pattern[i].$1, _pattern[i].$2),
    ];
  }

  _RoomState _state(_Room r) {
    if (r.used) return _RoomState.used;
    if (r.kind != _kindFilter) return _RoomState.outOfFilter;
    return _RoomState.available;
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.draft;
    final range = '${Fmt.time(d.startAt)}–${Fmt.time(d.endAt)}';

    Widget legend(Color fill, Color? border, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(3),
                border: border == null ? null : Border.all(color: border),
              ),
            ),
            const SizedBox(width: 4),
            Text(label, style: AppText.regular(10, AppColors.text600)),
          ],
        );

    Widget tile(_Room r) {
      final st = _state(r);
      final sel = _selected == r.code;
      final Color bg;
      final Border? border;
      Color codeColor = AppColors.text400;
      Color subColor = AppColors.text400;
      String sub = r.kind;
      if (sel) {
        bg = AppColors.navy;
        border = null;
        codeColor = Colors.white;
        subColor = AppColors.blueSoftText2;
      } else if (st == _RoomState.used) {
        bg = AppColors.border;
        border = null;
        sub = 'Terpakai';
      } else if (st == _RoomState.outOfFilter) {
        bg = AppColors.bgPage;
        border = Border.all(color: AppColors.border);
      } else {
        bg = Colors.white;
        border = Border.all(color: AppColors.navy);
        codeColor = AppColors.navy;
      }
      return GestureDetector(
        onTap: st == _RoomState.available
            ? () => setState(() => _selected = r.code)
            : null,
        child: Container(
          width: 70,
          height: 56,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
            border: border,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(r.code, style: AppText.semi(12, codeColor)),
              const SizedBox(height: 2),
              Text(sub, style: AppText.regular(9, subColor)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: PageBackground(
        bottomDecor: 'bg_bottom_detail',
        child: SafeArea(
          child: Column(
            children: [
              const BackTopBar(title: 'Reservasi Ruangan'),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const StepIndicator(current: 2),
                    const SizedBox(height: 16),
                    Text(
                      '${d.roomType} · ${d.building}, Lantai ${d.floor} · ${Fmt.dateShort(d.date)} · $range',
                      style: AppText.regular(12, AppColors.text600),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        legend(Colors.white, AppColors.navy, 'Tersedia'),
                        legend(AppColors.navy, null, 'Dipilih'),
                        legend(AppColors.border, null, 'Tidak tersedia'),
                        legend(AppColors.bgPage, AppColors.borderStrong,
                            'Di luar filter'),
                      ],
                    ),
                    const SizedBox(height: 16),
                    AppCard(
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [for (final r in _rooms) tile(r)],
                      ),
                    ),
                    const SizedBox(height: 16),
                    LabeledField(
                      label: 'SURAT PEMINJAMAN',
                      child: TapField(
                        text: _letter ?? 'Upload berkas (PDF)',
                        placeholder: _letter == null,
                        trailingIcon: 'ic_upload',
                        onTap: () async {
                          final n = await pickPdf(context);
                          if (n != null) setState(() => _letter = n);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              BottomActionBar(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(Fmt.dateMedium(d.date),
                        style: AppText.regular(11, AppColors.text500)),
                    Text(
                      _selected == null
                          ? 'Pilih ruang terlebih dahulu'
                          : '$_selected · ${d.roomType} · $range',
                      style: AppText.semi(14, Colors.black),
                    ),
                    const SizedBox(height: 10),
                    AppButton(
                      label: 'Lanjut',
                      onPressed: _selected == null
                          ? null
                          : () {
                              final c = ProviderScope.containerOf(context);
                              final ctrl = c.read(reservationsProvider.notifier);
                              final r = Reservation(
                                id: ctrl.nextId('D'),
                                title: '',
                                category: ReservationCategory.ruangan,
                                roomType: d.roomType,
                                building: d.building,
                                floor: d.floor,
                                roomCode: _selected,
                                start: d.startAt,
                                end: d.endAt,
                                status: ReservationStatus.draftLocal,
                                letterName: _letter,
                                purpose: 'Rapat organisasi',
                                meetingSummary: d.roomType == 'Meeting Room',
                              );
                              context.push('/form/detail', extra: r);
                            },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================ Ruangan 3

/// "Detail Pemesanan" — langkah 3 form ruangan, juga dipakai untuk Edit draft.
class BookingDetailScreen extends ConsumerStatefulWidget {
  const BookingDetailScreen({super.key, required this.reservation});

  final Reservation reservation;

  @override
  ConsumerState<BookingDetailScreen> createState() =>
      _BookingDetailScreenState();
}

class _BookingDetailScreenState extends ConsumerState<BookingDetailScreen> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.reservation.title);
  late final _org = TextEditingController(
      text: widget.reservation.organization ?? 'Dian Nuswantoro Computer Club');
  late final _phone = TextEditingController(text: widget.reservation.phone ?? '');
  late String _purpose = widget.reservation.purpose ?? 'Rapat organisasi';
  late String? _letter = widget.reservation.letterName;
  late bool _summary = widget.reservation.meetingSummary;

  static const _purposes = [
    'Rapat organisasi',
    'Perkuliahan',
    'Bimbingan',
    'Seminar',
    'Diskusi kelompok',
    'Lainnya',
  ];

  @override
  void dispose() {
    _title.dispose();
    _org.dispose();
    _phone.dispose();
    super.dispose();
  }

  Reservation _build(ReservationStatus status) {
    final r = widget.reservation;
    return r.copyWith(
      title: _title.text.trim(),
      organization: _org.text.trim(),
      phone: _phone.text.trim(),
      purpose: _purpose,
      letterName: _letter,
      meetingSummary: r.isMeetingRoom && _summary,
      status: status,
      draftDeadline: status.isDraft
          ? (r.draftDeadline ?? DateTime.now().add(const Duration(hours: 24)))
          : null,
    );
  }

  void _saveDraft() {
    if (!_form.currentState!.validate()) return;
    ref.read(reservationsProvider.notifier).upsert(_build(
        widget.reservation.status == ReservationStatus.draft
            ? ReservationStatus.draft
            : ReservationStatus.draftLocal));
    showSnack(context, 'Draft tersimpan.');
    context.go('/reservasi?tab=draft');
  }

  void _book() {
    if (!_form.currentState!.validate()) return;
    if (_letter == null) {
      showSnack(context, 'Unggah surat peminjaman (PDF) terlebih dahulu.');
      return;
    }
    ref
        .read(reservationsProvider.notifier)
        .upsert(_build(ReservationStatus.menunggu));
    context.go('/status/berhasil');
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.reservation;
    String? required(String? v) =>
        (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null;

    return Scaffold(
      body: PageBackground(
        bottomDecor: 'bg_bottom_detail',
        bottomDecorHeight: 177,
        child: SafeArea(
          child: Column(
            children: [
              const BackTopBar(title: 'Detail Pemesanan'),
              Expanded(
                child: Form(
                  key: _form,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      LabeledField(
                        label: 'NAMA KEGIATAN',
                        child: BoxTextField(
                          controller: _title,
                          hint: 'Contoh: Rapat Kerja DNCC',
                          validator: required,
                        ),
                      ),
                      const SizedBox(height: 14),
                      LabeledField(
                        label: 'ORGANISASI MAHASISWA / UKM',
                        child: BoxTextField(controller: _org, validator: required),
                      ),
                      const SizedBox(height: 14),
                      LabeledField(
                        label: 'NO HP',
                        child: BoxTextField(
                          controller: _phone,
                          hint: '08xxxxxxxxxx',
                          keyboardType: TextInputType.phone,
                          validator: required,
                        ),
                      ),
                      const SizedBox(height: 14),
                      LabeledField(
                        label: 'WAKTU PEMINJAMAN',
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(Fmt.dateLong(r.start),
                                  style: AppText.semi(15, AppColors.text900)),
                              const SizedBox(height: 6),
                              Text(
                                '${Fmt.time(r.start)} → ${Fmt.time(r.end)} WIB · ${r.roomType} ${r.roomCode}, ${r.building}',
                                style: AppText.regular(12, AppColors.text600),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      LabeledField(
                        label: 'KEPERLUAN',
                        child: TapField(
                          text: _purpose,
                          trailingIcon: 'ic_chevron_down',
                          onTap: () async {
                            final v = await pickOption(context,
                                title: 'Keperluan',
                                options: _purposes,
                                selected: _purpose);
                            if (v != null) setState(() => _purpose = v);
                          },
                        ),
                      ),
                      const SizedBox(height: 14),
                      LabeledField(
                        label: 'SURAT PEMINJAMAN',
                        child: TapField(
                          text: _letter ?? 'Upload berkas (PDF)',
                          placeholder: _letter == null,
                          trailingIcon: _letter == null ? 'ic_upload' : null,
                          trailing: _letter == null
                              ? null
                              : StatusChip(
                                  text: 'Ganti',
                                  fontSize: 12,
                                  background: AppColors.border,
                                  foreground: AppColors.text700,
                                ),
                          onTap: () async {
                            final n = await pickPdf(context);
                            if (n != null) setState(() => _letter = n);
                          },
                        ),
                      ),
                      if (r.isMeetingRoom) ...[
                        const SizedBox(height: 14),
                        SummaryToggleRow(
                          value: _summary,
                          onChanged: (v) => setState(() => _summary = v),
                        ),
                        const SizedBox(height: 8),
                        SummaryInfoBox(active: _summary),
                      ],
                      if (AppConfig.penaltyEnabled) ...[
                        const SizedBox(height: 14),
                        const _PenaltyWarning(),
                      ],
                    ],
                  ),
                ),
              ),
              BottomActionBar(
                child: Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Simpan Draft',
                        variant: ButtonVariant.outline,
                        onPressed: _saveDraft,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppButton(label: 'Pesan', onPressed: _book),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PenaltyWarning extends StatelessWidget {
  const _PenaltyWarning();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF9D4D6),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Peringatan Penalti', style: AppText.semi(16, AppColors.danger)),
          const SizedBox(height: 8),
          Text(
            '1. Jika total penalti mencapai 3 kali, akun Anda akan diblokir dan tidak dapat melakukan reservasi lagi.\n'
            '2. Jika tidak hadir atau konfirmasi kehadiran dalam 1 jam, reservasi akan hangus dan terkena penalti.\n'
            '3. Pengguna yang tidak menaati aturan akan dikenakan penalti baik dari sistem atau operator selama 1 minggu.',
            style: AppText.style(10.5, color: AppColors.danger, height: 1.7),
          ),
        ],
      ),
    );
  }
}

// ============================================================ Kendaraan

class VehicleFormScreen extends ConsumerStatefulWidget {
  const VehicleFormScreen({super.key});

  @override
  ConsumerState<VehicleFormScreen> createState() => _VehicleFormScreenState();
}

class _VehicleFormScreenState extends ConsumerState<VehicleFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name =
      TextEditingController(text: ref.read(authControllerProvider).user?.name);
  final _phone = TextEditingController();
  final _dest = TextEditingController();
  final _count = TextEditingController();
  final _desc = TextEditingController();
  DateTime _from = DateTime.now().add(const Duration(days: 1));
  DateTime _to = DateTime.now().add(const Duration(days: 2));
  String? _letter;

  @override
  void dispose() {
    for (final c in [_name, _phone, _dest, _count, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pick(bool from) async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: from ? _from : _to,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 180)),
    );
    if (d == null) return;
    setState(() {
      if (from) {
        _from = d;
        if (_to.isBefore(_from)) _to = _from;
      } else {
        _to = d.isBefore(_from) ? _from : d;
      }
    });
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    if (_letter == null) {
      showSnack(context, 'Unggah surat peminjaman (PDF) terlebih dahulu.');
      return;
    }
    final ctrl = ref.read(reservationsProvider.notifier);
    ctrl.upsert(Reservation(
      id: ctrl.nextId('K'),
      title: _desc.text.trim(),
      category: ReservationCategory.kendaraan,
      start: DateTime(_from.year, _from.month, _from.day, 7),
      end: DateTime(_to.year, _to.month, _to.day, 18),
      status: ReservationStatus.menunggu,
      organization: _name.text.trim(),
      phone: _phone.text.trim(),
      purpose: _desc.text.trim(),
      letterName: _letter,
      destination: _dest.text.trim(),
      participants: int.tryParse(_count.text.trim()),
      locationLabel: 'Kendaraan · ${_dest.text.trim()}',
    ));
    context.go('/status/berhasil');
  }

  @override
  Widget build(BuildContext context) {
    String? required(String? v) =>
        (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null;
    final summaryDest = _dest.text.isEmpty ? '-' : _dest.text;
    final summaryCount = _count.text.isEmpty ? '0' : _count.text;

    return Scaffold(
      body: PageBackground(
        bottomDecor: 'bg_bottom_detail',
        child: SafeArea(
          child: Column(
            children: [
              const BackTopBar(title: 'Reservasi Kendaraan'),
              Expanded(
                child: Form(
                  key: _form,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      LabeledField(
                        label: 'NAMA PEMINJAM',
                        child: BoxTextField(controller: _name, validator: required),
                      ),
                      const SizedBox(height: 12),
                      LabeledField(
                        label: 'NO HP',
                        child: BoxTextField(
                          controller: _phone,
                          keyboardType: TextInputType.phone,
                          hint: '08xxxxxxxxxx',
                          validator: required,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: LabeledField(
                              label: 'TUJUAN',
                              child: BoxTextField(
                                controller: _dest,
                                validator: required,
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: LabeledField(
                              label: 'JUMLAH PESERTA',
                              child: BoxTextField(
                                controller: _count,
                                keyboardType: TextInputType.number,
                                validator: (v) => int.tryParse(v ?? '') == null
                                    ? 'Isi angka'
                                    : null,
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      LabeledField(
                        label: 'KETERANGAN KEGIATAN',
                        child: BoxTextField(
                            controller: _desc, validator: required, maxLines: 2, minLines: 1),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: LabeledField(
                              label: 'MULAI',
                              child: TapField(
                                text: Fmt.dateSlash(_from),
                                trailingIcon: 'ic_calendar',
                                onTap: () => _pick(true),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: LabeledField(
                              label: 'SELESAI',
                              child: TapField(
                                text: Fmt.dateSlash(_to),
                                trailingIcon: 'ic_calendar',
                                onTap: () => _pick(false),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      LabeledField(
                        label: 'SURAT PEMINJAMAN',
                        child: TapField(
                          text: _letter ?? 'Upload berkas (PDF)',
                          placeholder: _letter == null,
                          trailingIcon: 'ic_upload',
                          onTap: () async {
                            final n = await pickPdf(context);
                            if (n != null) setState(() => _letter = n);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              BottomActionBar(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${Fmt.dateLong(_from)} - ${Fmt.dateLong(_to)}',
                        style: AppText.regular(11, AppColors.text500)),
                    Text('$summaryDest ·  $summaryCount Peserta',
                        style: AppText.semi(14, Colors.black)),
                    const SizedBox(height: 10),
                    AppButton(label: 'Reservasi Sekarang', onPressed: _submit),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================ GOR

class GorFormScreen extends ConsumerStatefulWidget {
  const GorFormScreen({super.key});

  @override
  ConsumerState<GorFormScreen> createState() => _GorFormScreenState();
}

class _GorFormScreenState extends ConsumerState<GorFormScreen> {
  late final List<DateTime> _days = List.generate(
      7, (i) => DateTime.now().add(Duration(days: i + 1)));
  late DateTime _day = _days.first;
  final Set<int> _hours = {};
  String _activity = 'Badminton';
  String? _letter;

  static const _slots = [8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19];

  /// Slot terpakai (contoh): berbeda tiap hari agar terlihat realistis.
  bool _used(int h) => (h + _day.day) % 6 == 0;

  void _toggle(int h) {
    setState(() {
      if (_hours.contains(h)) {
        _hours.remove(h);
        return;
      }
      _hours.add(h);
      // Jadikan rentang berurutan dari jam terkecil s.d. terbesar.
      final lo = _hours.reduce((a, b) => a < b ? a : b);
      final hi = _hours.reduce((a, b) => a > b ? a : b);
      final range = {for (var x = lo; x <= hi; x++) x};
      if (range.any(_used)) {
        _hours
          ..clear()
          ..add(h);
      } else {
        _hours
          ..clear()
          ..addAll(range);
      }
    });
  }

  void _submit() {
    if (_hours.isEmpty) {
      showSnack(context, 'Pilih jam terlebih dahulu.');
      return;
    }
    if (_letter == null) {
      showSnack(context, 'Unggah surat peminjaman (PDF) terlebih dahulu.');
      return;
    }
    final lo = _hours.reduce((a, b) => a < b ? a : b);
    final hi = _hours.reduce((a, b) => a > b ? a : b) + 1;
    final ctrl = ref.read(reservationsProvider.notifier);
    ctrl.upsert(Reservation(
      id: ctrl.nextId('G'),
      title: 'Latihan $_activity',
      category: ReservationCategory.gor,
      start: DateTime(_day.year, _day.month, _day.day, lo),
      end: DateTime(_day.year, _day.month, _day.day, hi),
      status: ReservationStatus.menunggu,
      activity: _activity,
      letterName: _letter,
      locationLabel: 'GOR Kampus',
    ));
    context.go('/status/berhasil');
  }

  @override
  Widget build(BuildContext context) {
    String? rangeText;
    if (_hours.isNotEmpty) {
      final lo = _hours.reduce((a, b) => a < b ? a : b);
      final hi = _hours.reduce((a, b) => a > b ? a : b) + 1;
      rangeText =
          '${lo.toString().padLeft(2, '0')}.00 – ${hi.toString().padLeft(2, '0')}.00';
    }

    return Scaffold(
      body: PageBackground(
        bottomDecor: 'bg_bottom_detail',
        child: SafeArea(
          child: Column(
            children: [
              const BackTopBar(title: 'Reservasi GOR'),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text('PILIH TANGGAL', style: AppText.fieldLabel()),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (var i = 0; i < _days.length; i++) ...[
                          if (i > 0) const SizedBox(width: 6),
                          Expanded(child: _dayTile(_days[i])),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text('PILIH JAM', style: AppText.fieldLabel()),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [for (final h in _slots) _slotTile(h)],
                    ),
                    const SizedBox(height: 12),
                    LabeledField(
                      label: 'JENIS KEGIATAN',
                      child: TapField(
                        text: _activity,
                        trailingIcon: 'ic_chevron_down',
                        onTap: () async {
                          final v = await pickOption(context,
                              title: 'Jenis kegiatan',
                              options: const ['Badminton', 'Futsal', 'Basket', 'Voli'],
                              selected: _activity);
                          if (v != null) setState(() => _activity = v);
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    LabeledField(
                      label: 'SURAT PEMINJAMAN',
                      child: TapField(
                        text: _letter ?? 'Upload berkas (PDF)',
                        placeholder: _letter == null,
                        trailingIcon: 'ic_upload',
                        onTap: () async {
                          final n = await pickPdf(context);
                          if (n != null) setState(() => _letter = n);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              BottomActionBar(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(Fmt.dateMedium(_day),
                        style: AppText.regular(11, AppColors.text500)),
                    Text(rangeText ?? 'Pilih jam',
                        style: AppText.semi(14, Colors.black)),
                    const SizedBox(height: 10),
                    AppButton(label: 'Reservasi Sekarang', onPressed: _submit),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dayTile(DateTime d) {
    final sel = Fmt.isSameDay(d, _day);
    return Material(
      color: sel ? AppColors.navy : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: sel ? BorderSide.none : const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => setState(() {
          _day = d;
          _hours.clear();
        }),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              Text(Fmt.weekdayShortUpper(d),
                  style: AppText.regular(
                      10, sel ? AppColors.blueSoftText2 : AppColors.text500)),
              const SizedBox(height: 2),
              Text('${d.day}',
                  style: AppText.semi(15, sel ? Colors.white : AppColors.text900)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _slotTile(int h) {
    final used = _used(h);
    final sel = _hours.contains(h);
    final label = '${h.toString().padLeft(2, '0')}.00';
    return Material(
      color: sel
          ? AppColors.navy
          : used
              ? AppColors.border
              : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: sel || used
            ? BorderSide.none
            : const BorderSide(color: AppColors.borderStrong),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: used ? null : () => _toggle(h),
        child: SizedBox(
          width: 80,
          height: 34,
          child: Center(
            child: Text(
              label,
              style: sel
                  ? AppText.semi(12, Colors.white)
                  : AppText.regular(
                      12, used ? AppColors.text400 : AppColors.text900),
            ),
          ),
        ),
      ),
    );
  }
}
