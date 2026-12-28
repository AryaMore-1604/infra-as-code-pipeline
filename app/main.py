from fastapi import FastAPI

app = FastAPI(
    title="Infrastructure as Code Pipeline API",
    version="1.0.0",
)


@app.get("/")
def home():
    return {
        "message": "Infrastructure as Code Pipeline API",
        "status": "running",
    }


@app.get("/health")
def health():
    return {"status": "healthy"}
