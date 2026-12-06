from agent.cover_letter import GeminiCoverLetterGenerator
from backend.main import app
from backend.scoring_engine import GeminiScoringProvider


def test_production_scoring_and_cover_letters_use_gemini_only():
    assert isinstance(app.state.scoring_engine.primary, GeminiScoringProvider)
    assert app.state.scoring_engine.fallback is None
    assert type(app.state.cover_letter_generator) is GeminiCoverLetterGenerator
