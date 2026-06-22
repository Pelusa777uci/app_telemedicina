import os
import requests
import time

# ==========================================
# 1. PREPARACIÓN DEL LABORATORIO
# ==========================================
DIRECTORIOS = {
    "melanoma": "dataset_isic/entrenamiento/melanoma_maligno",
    "nevus": "dataset_isic/entrenamiento/nevus_benigno"
}

for ruta in DIRECTORIOS.values():
    os.makedirs(ruta, exist_ok=True)

# NUEVA API V2 OFICIAL DE ISIC ARCHIVE
API_BASE_URL = "https://api.isic-archive.com/api/v2"

def descargar_imagenes(diagnostico, carpeta_destino, cantidad=1000):
    print(f"\nIniciando búsqueda masiva de {cantidad} casos de {diagnostico.upper()}...")
    
    busqueda = "melanoma" if diagnostico == "malignant" else "nevus"
    url_busqueda = f"{API_BASE_URL}/images/?query=diagnosis:{busqueda}&limit=100"
    
    imagenes_descargadas = 0
    requests.packages.urllib3.disable_warnings()

    while url_busqueda and imagenes_descargadas < cantidad:
        try:
            respuesta = requests.get(url_busqueda, verify=False)
            respuesta.raise_for_status()
            datos = respuesta.json()
            lista_imagenes = datos.get('results', [])
            
            url_busqueda = datos.get('next') 
        except Exception as e:
            print(f"Error al conectar con la base de datos ISIC: {e}")
            break

        for img in lista_imagenes:
            if imagenes_descargadas >= cantidad:
                break
                
            img_id = img['isic_id']
            url_descarga = img['files']['full']['url']
            
            try:
                img_data = requests.get(url_descarga, verify=False).content
                ruta_guardado = os.path.join(carpeta_destino, f"{img_id}.jpg")
                
                with open(ruta_guardado, 'wb') as f:
                    f.write(img_data)
                
                imagenes_descargadas += 1
                print(f"[{imagenes_descargadas}/{cantidad}] Descargado: {img_id}.jpg ({busqueda})")
                
                time.sleep(0.2) 
                
            except Exception as e:
                print(f"Fallo al descargar {img_id}: {e}")
                continue

    print(f"✅ ¡Descarga de {diagnostico} completada con {imagenes_descargadas} imágenes!")

if __name__ == "__main__":
    print("=== INICIANDO EXTRACCIÓN MASIVA DEL ISIC ARCHIVE (API V2.0) ===")
    
    # Aquí están los 1000 garantizados
    descargar_imagenes("malignant", DIRECTORIOS["melanoma"], cantidad=1000)
    descargar_imagenes("benign", DIRECTORIOS["nevus"], cantidad=1000)
    
    print("\n¡Laboratorio de IA listo! Revisa tu carpeta 'dataset_isic'.")