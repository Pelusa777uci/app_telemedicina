import tensorflow as tf
from tensorflow.keras import layers, models, callbacks
import os

print("=== INICIANDO ENTRENAMIENTO DOCTORAL: OPTIMIZADO Y AUDITABLE ===")

# --- FASE 1: PREPARACIÓN Y OPTIMIZACIÓN DE DATOS ---
TAMANO_IMAGEN = (224, 224)
DIRECTORIO_DATOS = "dataset_isic/entrenamiento"

dataset_entrenamiento = tf.keras.utils.image_dataset_from_directory(
    DIRECTORIO_DATOS, validation_split=0.2, subset="training",
    seed=123, image_size=TAMANO_IMAGEN, batch_size=32
)
dataset_validacion = tf.keras.utils.image_dataset_from_directory(
    DIRECTORIO_DATOS, validation_split=0.2, subset="validation",
    seed=123, image_size=TAMANO_IMAGEN, batch_size=32
)

# Optimizamos para que la CPU prepare los datos mientras la GPU entrena
AUTOTUNE = tf.data.AUTOTUNE
dataset_entrenamiento = dataset_entrenamiento.cache().shuffle(1000).prefetch(buffer_size=AUTOTUNE)
dataset_validacion = dataset_validacion.cache().prefetch(buffer_size=AUTOTUNE)

# --- FASE 2: FINE-TUNING DE ALTA ESPECIALIZACIÓN ---
base_model = tf.keras.applications.MobileNetV2(
    input_shape=(224, 224, 3), include_top=False, weights='imagenet'
)
# Descongelamos las últimas 20 capas para que la IA aprenda texturas cutáneas
base_model.trainable = True
for layer in base_model.layers[:-20]:
    layer.trainable = False

modelo = models.Sequential([
    layers.InputLayer(input_shape=(224, 224, 3)),
    layers.RandomFlip("horizontal_and_vertical"),
    layers.RandomRotation(0.2),
    layers.Lambda(tf.keras.applications.mobilenet_v2.preprocess_input),
    base_model,
    layers.GlobalAveragePooling2D(),
    layers.Dense(128, activation='relu'),
    layers.Dropout(0.5),
    layers.Dense(1, activation='sigmoid')
])

modelo.compile(
    optimizer=tf.keras.optimizers.Adam(learning_rate=1e-5), 
    loss='binary_crossentropy',
    metrics=['accuracy']
)

# --- FASE 3: SEGURO DE VIDA Y ENTRENAMIENTO ---
callbacks_lista = [
    callbacks.EarlyStopping(monitor='val_loss', patience=3, restore_best_weights=True),
    callbacks.ModelCheckpoint(filepath='modelo_dermatologia.keras', save_best_only=True)
]

print("\n>>> Iniciando ciclo de entrenamiento...")
modelo.fit(
    dataset_entrenamiento,
    validation_data=dataset_validacion,
    epochs=20,
    callbacks=callbacks_lista
)

# --- FASE 4: AUDITORÍA FINAL ---
print("\n=== AUDITORÍA DEL MODELO ===")
loss, accuracy = modelo.evaluate(dataset_validacion)
print(f"Precisión final sobre datos no vistos: {accuracy*100:.2f}%")
print("\n✅ Entrenamiento finalizado. Modelo optimizado guardado.")