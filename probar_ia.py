import tensorflow as tf
import numpy as np
from tensorflow.keras.preprocessing import image
import os
import sys

# Apagamos los mensajes técnicos de información
os.environ['TF_CPP_MIN_LOG_LEVEL'] = '2'

print("=== INICIANDO CONSULTORIO DE DIAGNÓSTICO IA ===")

# 1. Cargar el "cerebro"
try:
    # Importamos la función exacta que la IA olvidó cómo leer
    from tensorflow.keras.applications.mobilenet_v2 import preprocess_input
    
    # Le pasamos el 'diccionario' custom_objects para que la reconozca al despertar
    modelo = tf.keras.models.load_model(
        'modelo_dermatologia.keras', 
        custom_objects={'preprocess_input': preprocess_input},
        safe_mode=False
    )
    print("✅ Modelo clínico cargado correctamente.")
except Exception as e:
    print(f"❌ Error real al despertar la IA: {e}")
    sys.exit()

def analizar_lesion(ruta_imagen):
    print(f"\nAnalizando fotografía: {ruta_imagen}...")
    
    # 2. Preprocesamiento de la imagen
    img = image.load_img(ruta_imagen, target_size=(224, 224))
    img_array = image.img_to_array(img)
    img_array = np.expand_dims(img_array, axis=0)

    # 3. Predicción Matemática
    prediccion = modelo.predict(img_array, verbose=0)
    probabilidad_maligno = prediccion[0][0] * 100

    # 4. Traducción Clínica
    print("\n" + "="*35)
    print("      REPORTE DE TRIAJE IA")
    print("="*35)
    print(f"Índice de Sospecha de Malignidad: {probabilidad_maligno:.2f}%\n")
    
    if probabilidad_maligno > 50.0:
        print("🔴 CLASIFICACIÓN: MELANOMA")
        print("ALERTA: Alto riesgo de malignidad detectado.")
    else:
        print("🟢 CLASIFICACIÓN: NEVUS BENIGNO")
        print("Bajo riesgo clínico detectado.")
    print("="*35 + "\n")

if __name__ == "__main__":
    foto_prueba = 'prueba.jpg'
    
    if os.path.exists(foto_prueba):
        analizar_lesion(foto_prueba)
    else:
        print(f"\n⚠️ FOTO NO ENCONTRADA: {foto_prueba}")