import os
from dotenv import load_dotenv
load_dotenv()

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from .models.database import Base, engine
from . import models  # register metadata
from .api.routes import router
from .api.ocr_routes import router as ocr_router
from .api.catalogue_routes import router as catalogue_router

Base.metadata.create_all(bind=engine)
app = FastAPI(title="AgriShield AI API", version="0.1.0", description="Database-first pesticide record search and explainable matching.")
origins = [origin.strip() for origin in os.getenv("ALLOWED_ORIGINS", "http://localhost:3000,http://localhost:8080,http://localhost:5173").split(",") if origin.strip()]
app.add_middleware(CORSMiddleware, allow_origins=origins, allow_methods=["GET", "POST"], allow_headers=["*"])
app.include_router(router, prefix="/api/v1")

app.include_router(ocr_router, prefix="/api/v1")
app.include_router(catalogue_router, prefix="/api/v1")
