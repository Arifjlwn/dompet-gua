import 'package:dompet_gua/features/nfc/repositories/nfc_terminal_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final repo = NfcTerminalRepository();

  group('NfcTerminalRepository.resolveAlias', () {
    final aliases = <String, String>{
      '18300900-FC750000': 'HARMONI EXCHANGE',
      '18300900-*': 'TOL JASA MARGA',
      '2901*':
          'TOP UP UMUM', // hapus tanda "-" supaya cocok dengan 29019999-...
      '29010100-*': 'GOPAY',
      '*': 'JANGAN DIPAKAI',
    };

    test('prioritaskan exact match dibanding prefix wildcard', () {
      expect(
        repo.resolveAlias('18300900-FC750000', aliases),
        'HARMONI EXCHANGE',
      );
    });

    test('cocokkan wildcard prefix jika exact match tidak ada', () {
      expect(repo.resolveAlias('29010100-DFD80F00', aliases), 'GOPAY');
    });

    test('pilih prefix paling panjang saat lebih dari satu wildcard cocok', () {
      expect(repo.resolveAlias('29010100-948A0000', aliases), 'GOPAY');
      expect(repo.resolveAlias('29019999-11110000', aliases), 'TOP UP UMUM');
    });

    test('normalisasi huruf kecil dan spasi di awal atau akhir', () {
      expect(repo.resolveAlias('  29010100-abcd1234  ', aliases), 'GOPAY');
      expect(
        repo.resolveAlias('18300900-fc750000', aliases),
        'HARMONI EXCHANGE',
      );
    });

    test('abaikan input kosong, null, aliases kosong, dan bintang tunggal', () {
      expect(repo.resolveAlias(null, aliases), isNull);
      expect(repo.resolveAlias('   ', aliases), isNull);
      expect(repo.resolveAlias('29010100-AAAA', {}), isNull);
      expect(repo.resolveAlias('99999999-0000', aliases), isNull);
    });
  });

  group('NfcTerminalRepository.normalizeCardKey', () {
    test('menghapus spasi dan mengubah ke huruf kapital', () {
      expect(
        NfcTerminalRepository.normalizeCardKey(' 6032 9824  0037 9531 '),
        '6032982400379531',
      );
      expect(NfcTerminalRepository.normalizeCardKey('ab cd 12'), 'ABCD12');
    });
  });
}
