import 'dart:io';
import 'dart:math';

import 'package:laci/core/services/license_service.dart';

const _validPlans = {'monthly', 'yearly', 'lifetime'};

void main(List<String> args) {
  if (args.isEmpty || args.contains('-h') || args.contains('--help')) {
    _printUsage();
    exit(0);
  }

  final plan = args.first.trim().toLowerCase();
  if (!_validPlans.contains(plan)) {
    stderr.writeln('Error: plan tidak valid "$plan".');
    stderr.writeln('Pilih salah satu: monthly, yearly, lifetime.\n');
    _printUsage();
    exit(1);
  }

  String? customOrderId;
  int count = 1;

  for (var i = 1; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--count' || arg == '-n') {
      if (i + 1 >= args.length) {
        stderr.writeln('Error: --count membutuhkan angka.');
        exit(1);
      }
      final parsed = int.tryParse(args[++i]);
      if (parsed == null || parsed < 1 || parsed > 100) {
        stderr.writeln('Error: --count harus angka antara 1 sampai 100.');
        exit(1);
      }
      count = parsed;
    } else if (!arg.startsWith('-')) {
      customOrderId ??= arg;
    }
  }

  final planLabel = switch (plan) {
    'monthly' => 'Pro Bulanan (30 hari)',
    'yearly' => 'Pro Tahunan (365 hari)',
    _ => 'Pro Permanen (Lifetime)',
  };

  stdout.writeln('=== Laci POS Voucher Generator ===');
  stdout.writeln('Paket : $planLabel');
  stdout.writeln('Jumlah: $count kode\n');

  final random = Random.secure();
  for (var i = 0; i < count; i++) {
    final orderId = customOrderId != null
        ? (count == 1 ? customOrderId : '$customOrderId${i + 1}')
        : _randomOrderId(random);

    final code = LicenseService.generateVoucherCode(
      plan: plan,
      orderId: orderId,
    );
    final check = LicenseService.validateCode(code);
    if (!check.isValid) {
      stderr.writeln('Gagal memvalidasi kode yang dibuat: $code');
      exit(1);
    }

    stdout.writeln('${i + 1}. $code');
  }
}

String _randomOrderId(Random random) {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  return List.generate(6, (_) => chars[random.nextInt(chars.length)]).join();
}

void _printUsage() {
  stdout.writeln('''
Cara pakai:
  dart run tool/generate_voucher.dart <plan> [orderId] [--count N]

Parameter:
  plan        : monthly | yearly | lifetime
  orderId     : (opsional) ID pesanan/pembeli, mis. ORD001. Jika kosong, dibuat acak.
  --count, -n : (opsional) jumlah kode yang ingin dibuat (1-100, default: 1)

Contoh:
  dart run tool/generate_voucher.dart monthly
  dart run tool/generate_voucher.dart yearly ORD001
  dart run tool/generate_voucher.dart yearly BATCH --count 5
  dart run tool/generate_voucher.dart lifetime VIP01
''');
}
