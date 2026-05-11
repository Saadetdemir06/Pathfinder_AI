from fastapi import FastAPI, UploadFile, File, Form
from pydantic import BaseModel
from dotenv import load_dotenv
from google import genai
from google.genai import types
import os
import json
from fastapi.middleware.cors import CORSMiddleware

load_dotenv()

app = FastAPI()

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

API_KEY = os.getenv("GEMINI_API_KEY")
client = genai.Client(api_key=API_KEY)


class TaskRequest(BaseModel):
    field: str
    level: str
    duration: int
    day: int | None = None
    previousTasks: str | None = ""


class CodeAnalysisRequest(BaseModel):
    task: str
    code: str


class MentorChatRequest(BaseModel):
    message: str
    field: str = ""
    level: str = ""
    day: int = 1
    currentTask: str = ""
    lastAnalysis: str = ""
    history: str = ""


@app.get("/")
def home():
    return {"message": "Pathfinder AI Backend Running"}


@app.post("/generate-task")
def generate_task(request: TaskRequest):
    prompt = f"""
Bilgisayar mühendisliği öğrencisi için görev üret.

Alan:
{request.field}

Seviye:
{request.level}

Süre:
{request.duration} günlük sanal staj

Gün:
{request.day}

Bu kullanıcıya daha önce verilen görevler:
{request.previousTasks}

ÖNEMLİ:
Daha önce verilen görevlerin aynısını veya çok benzerini verme.
Görev, mevcut güne uygun olarak önceki görevlerin devamı gibi olsun.

Sadece bugün için 1 görev üret.

Kısa ve profesyonel yaz.

Şu formatta dön:

Başlık:
Açıklama:
Teknolojiler:
Teslim:
Zorluk:
"""

    try:
        response = client.models.generate_content(
            model="gemini-3-flash-preview",
            contents=prompt
        )

        return {
            "success": True,
            "source": "gemini",
            "response": response.text
        }

    except Exception as e:
        try:
            with open("tasks.json", "r", encoding="utf-8") as file:
                data = json.load(file)

            task_list = data.get(request.field, {}).get(request.level, [])

            if len(task_list) > 0:
                task = task_list[0]

                return {
                    "success": True,
                    "source": "fallback_json",
                    "response": f"""
Başlık:
{task['title']}

Açıklama:
{task['description']}

Teknolojiler:
Python, FastAPI
"""
                }

        except Exception as json_error:
            return {
                "success": False,
                "error": f"Gemini hatası: {str(e)} | JSON hatası: {str(json_error)}"
            }

        return {
            "success": False,
            "error": str(e)
        }


@app.post("/analyze-code")
def analyze_code(request: CodeAnalysisRequest):
    prompt = f"""
Sen bir bilgisayar mühendisliği staj mentörüsün.

Aşağıdaki görev için öğrencinin yazdığı kodu değerlendir.

Görev:
{request.task}

Öğrencinin kodu:
{request.code}

Cevabı kısa, net ve profesyonel ver.

Şu formatta dön:

Puan:
Güçlü Yönler:
Eksikler:
Öneriler:
"""

    try:
        response = client.models.generate_content(
            model="gemini-3-flash-preview",
            contents=prompt
        )

        return {
            "success": True,
            "source": "gemini",
            "analysis": response.text
        }

    except Exception as e:
        return {
            "success": True,
            "source": "fallback",
            "analysis": f"""
Puan:
70/100

Güçlü Yönler:
Kod yapısı genel olarak anlaşılır.

Eksikler:
AI servisine ulaşılamadığı için detaylı analiz yapılamadı.

Öneriler:
Kodunu fonksiyonlara ayır, hata yönetimi ekle ve değişken isimlerini daha açıklayıcı kullan.

Hata:
{str(e)}
"""
        }


@app.post("/analyze-submission")
async def analyze_submission(
    task: str = Form(...),
    description: str = Form(""),
    code: str = Form(""),
    image: UploadFile = File(None),
):
    prompt = f"""
Sen bir bilgisayar mühendisliği staj mentörüsün.

Öğrencinin teslimini değerlendir.

Görev:
{task}

Açıklama:
{description}

Kod:
{code}

Eğer görsel varsa bunu devre şeması, ekran görüntüsü, bağlantı diyagramı veya proje çıktısı gibi düşün.

Şu formatta kısa ve profesyonel değerlendir:

Puan:
Güçlü Yönler:
Eksikler:
Görsel/Şema Yorumu:
Öneriler:
"""

    try:
        if image is not None:
            image_bytes = await image.read()

            response = client.models.generate_content(
                model="gemini-3-flash-preview",
                contents=[
                    prompt,
                    types.Part.from_bytes(
                        data=image_bytes,
                        mime_type=image.content_type
                    )
                ]
            )
        else:
            response = client.models.generate_content(
                model="gemini-3-flash-preview",
                contents=prompt
            )

        return {
            "success": True,
            "source": "gemini",
            "analysis": response.text
        }

    except Exception as e:
        return {
            "success": True,
            "source": "fallback",
            "analysis": f"""
Puan:
70/100

Güçlü Yönler:
Teslim alınmıştır.

Eksikler:
AI görsel analiz servisine ulaşılamadığı için detaylı görsel yorum yapılamadı.

Görsel/Şema Yorumu:
Manuel kontrol önerilir.

Öneriler:
Kod, açıklama ve görseli birlikte daha düzenli sun.

Hata:
{str(e)}
"""
        }


@app.post("/mentor-chat")
def mentor_chat(request: MentorChatRequest):
    prompt = f"""
Sen CENG AI adlı kişisel mühendislik mentörüsün.

Kullanıcıya samimi, kısa, teknik ve uygulanabilir cevaplar ver.
Gerekirse adım adım anlat.

Kullanıcının alanı:
{request.field}

Seviyesi:
{request.level}

Günü:
{request.day}

Aktif görevi:
{request.currentTask}

Son analiz sonucu:
{request.lastAnalysis}

Geçmiş görevleri:
{request.history}

Kullanıcının sorusu:
{request.message}

Cevap verirken:
- Gereksiz uzun yazma.
- Teknikse adım adım anlat.
- Kurulum hatasıysa terminal komutlarını ver.
- Kariyer sorusuysa net yol haritası ver.
- Görevle ilgiliyse mevcut göreve göre yardım et.
"""

    try:
        response = client.models.generate_content(
            model="gemini-3-flash-preview",
            contents=prompt
        )

        return {
            "success": True,
            "source": "gemini",
            "response": response.text
        }

    except Exception as e:
        return {
            "success": False,
            "source": "fallback",
            "response": f"CENG şu an cevap veremedi. Backend/Gemini bağlantısını kontrol et.\n\nHata: {str(e)}"
        }