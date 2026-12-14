# Créditos

No se usa ningún recurso de Age of Empires ni de otros juegos comerciales (constitución,
principio I).

## Recursos externos

| Recurso | Autor | Fuente | Licencia | Uso |
|---|---|---|---|---|
| Modular Character Outfits - Fantasy | Quaternius | https://quaternius.itch.io/modular-character-outfits-fantasy | CC0 1.0 | Modelos de origen de los aldeanos (`art/source/quaternius/`) |
| Universal Base Characters | Quaternius | https://quaternius.itch.io/universal-base-characters | CC0 1.0 | Cabezas y pelo |
| Universal Animation Library | Quaternius | https://quaternius.itch.io/universal-animation-library | CC0 1.0 | Animaciones |
| Universal Animation Library 2 | Quaternius | https://quaternius.itch.io/universal-animation-library-2 | CC0 1.0 | Animaciones |

## Arte propio

El arte que se ve hoy en el juego (terreno, recursos, edificios, aldeanos, iconos y paneles) está **generado
con IA en local** a partir de guías propias y convertido a pixel art con los scripts de `art/ia/` (ver
`docs/ART.md`). Los efectos los dibuja el juego por código. No se ha dado a la IA ninguna imagen de otros
juegos, ni se ha pedido imitar a un juego o artista concreto.

| Herramienta | Autor | Licencia | Uso |
|---|---|---|---|
| [FLUX.2 klein 4B](https://huggingface.co/black-forest-labs/FLUX.2-klein-4B) | Black Forest Labs | Apache 2.0 | Modelo de imagen |
| [ComfyUI](https://github.com/comfyanonymous/ComfyUI) | Comfy Org | GPL 3.0 | Ejecuta el modelo en local |
| [Blender](https://www.blender.org/) | Blender Foundation | GPL | Poses del aldeano |
| [LCM Dreamshaper v7](https://huggingface.co/SimianLuo/LCM_Dreamshaper_v7) | SimianLuo | ver ficha del modelo | Modelo de imagen del motor ligero |
| [ControlNet v1.1 OpenPose](https://huggingface.co/lllyasviel/control_v11p_sd15_openpose) y [Annotators](https://huggingface.co/lllyasviel/Annotators) | lllyasviel | ver ficha del modelo | Pose de los personajes |
| [IP-Adapter SD 1.5](https://huggingface.co/h94/IP-Adapter) | h94 (Tencent AI Lab) | ver ficha del modelo | Mismo personaje en todos los fotogramas |
| [Pixel Art Redmond 1.5](https://huggingface.co/artificialguybr/pixelartredmond-1-5v-pixel-art-loras-for-sd-1-5) | artificialguybr | ver ficha del modelo | LoRA de pixel art |
| [rembg](https://github.com/danielgatis/rembg) (u2netp) | Daniel Gatis | MIT | Recorte del fondo |
| [diffusers](https://github.com/huggingface/diffusers) | Hugging Face | Apache 2.0 | Ejecuta el motor ligero |

Son solo herramientas de generación: no se distribuyen con el juego y sus licencias no se aplican a las
imágenes resultantes.

Cualquier recurso externo que se añada se registrará aquí con autor, fuente y licencia
(CC0, CC-BY o propia).
