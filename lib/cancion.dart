class Cancion {
  final String artista;
  final String titulo;
  final String imagen;
  final String audio;

  final String tipo;
  final String? album;
  final String? albumId;
  final String? descripcionAlbum;
  final String? genero;
  final int? anio;
  final String? duracion;
  final int? numero;

  Cancion({
    required this.artista,
    required this.titulo,
    required this.imagen,
    required this.audio,
    this.tipo = 'sencillo',
    this.album,
    this.albumId,
    this.descripcionAlbum,
    this.genero,
    this.anio,
    this.duracion,
    this.numero,
  });
}
