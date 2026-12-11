import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../service/mapa_service.dart';

class LocalizacaoScreen extends StatelessWidget {
  const LocalizacaoScreen({super.key});

  static const Color _dourado = Color(0xFFD9AB62);
  static const Color _fundo = Color(0xFF171717);
  static const Color _cartao = Color(0xFF292929);

  static const String _endereco =
      'R. Maria Augusta Salesse, 18 - Centro, Colatina - ES, 29700-320';
  static const LatLng _ponto = LatLng(-19.534214, -40.6303694);

  static const String _segundaSexta = '8h30 às 19h';
  static const String _sabado = '8h30 às 14h';
  static const String _domingo = 'Fechado';

  // Exibe uma mensagem na tela.
  void _mostrarAviso(BuildContext context, String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  // Abre a rota utilizando o MapaService.
  Future<void> _abrirRota(BuildContext context) async {
    if (_endereco.trim().isEmpty) {
      _mostrarAviso(context, 'Cadastre o endereço da barbearia primeiro.');
      return;
    }

    try {
      final abriu = await MapaService.abrirRota(_endereco);

      if (!abriu && context.mounted) {
        _mostrarAviso(context, 'Não foi possível abrir o Google Maps.');
      }
    } catch (erro) {
      if (context.mounted) {
        _mostrarAviso(context, 'Ocorreu um erro ao abrir o mapa.');
      }
    }
  }

  // Componente reutilizável para os horários.
  Widget _linhaHorario(String dia, String horario) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(dia, style: const TextStyle(color: Colors.white70)),
          ),
          Text(
            horario,
            style: const TextStyle(
              color: _dourado,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _fundo,

      appBar: AppBar(
        backgroundColor: _fundo,
        title: const Text('Nossa Localização'),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Venha nos visitar! 📍',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 8),

              const Text(
                'Estamos esperando por você.',
                style: TextStyle(color: Colors.grey),
              ),

              const SizedBox(height: 24),

              // INFORMAÇÕES DO ENDEREÇO
              Card(
                color: _cartao,
                child: Padding(
                  padding: const EdgeInsets.all(16),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.location_on, color: _dourado),
                          SizedBox(width: 10),
                          Text(
                            'JESSE BARBEARIA',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      Text(
                        _endereco.isEmpty
                            ? 'Endereço ainda não cadastrado'
                            : _endereco,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // LOCALIZAÇÃO E BOTÃO COMO CHEGAR
              Card(
                color: _cartao,
                child: Padding(
                  padding: const EdgeInsets.all(16),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.map_outlined, color: _dourado),
                          SizedBox(width: 10),
                          Text(
                            'Onde estamos',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          height: 230,
                          child: Stack(
                            children: [
                              FlutterMap(
                                options: const MapOptions(
                                  initialCenter: _ponto,
                                  initialZoom: 17,
                                ),
                                children: [
                                  TileLayer(
                                    urlTemplate:
                                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                    userAgentPackageName:
                                        'com.jessebarbearia.app',
                                  ),
                                  const MarkerLayer(
                                    markers: [
                                      Marker(
                                        point: _ponto,
                                        width: 48,
                                        height: 48,
                                        child: Icon(
                                          Icons.location_pin,
                                          size: 44,
                                          color: Color(0xFFB82727),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Positioned(
                                right: 4,
                                bottom: 4,
                                child: Material(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(4),
                                  child: InkWell(
                                    onTap: () => launchUrl(
                                      Uri.parse(
                                        'https://www.openstreetmap.org/copyright',
                                      ),
                                      mode: LaunchMode.externalApplication,
                                    ),
                                    child: const Padding(
                                      padding: EdgeInsets.all(4),
                                      child: Text(
                                        '© OpenStreetMap contributors',
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      ElevatedButton.icon(
                        onPressed: () => _abrirRota(context),
                        icon: const Icon(Icons.navigation),
                        label: const Text('COMO CHEGAR'),

                        style: ElevatedButton.styleFrom(
                          backgroundColor: _dourado,
                          foregroundColor: _fundo,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // HORÁRIO DE FUNCIONAMENTO
              Card(
                color: _cartao,
                child: Padding(
                  padding: const EdgeInsets.all(16),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.access_time, color: _dourado),
                          SizedBox(width: 10),
                          Text(
                            'Horário de Funcionamento',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      _linhaHorario('Segunda a sexta', _segundaSexta),

                      const Divider(),

                      _linhaHorario('Sábado', _sabado),

                      const Divider(),

                      _linhaHorario('Domingo', _domingo),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
