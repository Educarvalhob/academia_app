import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

/// Formatação de datas e horas em português (pt_BR), usada em todo o app.
class Formatos {
  Formatos._();

  /// Carrega os nomes de dias e meses em português. Chamar uma vez no início.
  static Future<void> iniciar() async {
    await initializeDateFormatting('pt_BR');
    Intl.defaultLocale = 'pt_BR';
  }

  /// 09/11/2026
  static String data(DateTime d) => DateFormat('dd/MM/yyyy', 'pt_BR').format(d);

  /// 18:30
  static String hora(DateTime d) => DateFormat('HH:mm', 'pt_BR').format(d);

  /// Segunda-feira, 10 de novembro
  static String dia(DateTime d) {
    final texto = DateFormat("EEEE, d 'de' MMMM", 'pt_BR').format(d);
    return texto[0].toUpperCase() + texto.substring(1);
  }

  /// 45 min, 1h, 1h30
  static String duracao(int minutos) {
    if (minutos < 60) return '$minutos min';
    final h = minutos ~/ 60;
    final m = minutos % 60;
    return m == 0 ? '${h}h' : '${h}h${m.toString().padLeft(2, '0')}';
  }

  /// 45s, 1 min, 1 min 30s
  static String descanso(int segundos) {
    if (segundos < 60) return '${segundos}s';
    final m = segundos ~/ 60;
    final s = segundos % 60;
    return s == 0 ? '$m min' : '$m min ${s}s';
  }

  /// Só a data (sem horário), para agrupar e filtrar por dia.
  static DateTime soDia(DateTime d) => DateTime(d.year, d.month, d.day);

  /// 2026-11-09, formato aceito pela API em ?de= e ?ate=.
  static String dataApi(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
}
