"""Notify the digest recipient about repeated scheduled scoring deferrals."""

from html import escape

from agent.digest import Digest
from agent.email_delivery import EmailSender
from backend.database import database_connection


async def notify_scoring_backlog(
    *, provider_waiting: int, budget_waiting: int, sender: EmailSender, recipient: str
) -> bool:
    waiting = provider_waiting + budget_waiting
    async with database_connection() as connection:
        if not waiting:
            await connection.execute("DELETE FROM scoring_backlog_alert WHERE id = 1")
            await connection.commit()
            return False
        cursor = await connection.execute(
            """
            INSERT INTO scoring_backlog_alert (id, consecutive_runs, first_seen_at)
            VALUES (1, 1, CURRENT_TIMESTAMP)
            ON CONFLICT (id) DO UPDATE SET consecutive_runs = consecutive_runs + 1
            RETURNING consecutive_runs, first_seen_at,
                last_alert_at IS NULL OR last_alert_at <= datetime('now', '-1 day') AS due
            """
        )
        state = await cursor.fetchone()
        await cursor.close()
        await connection.commit()
        runs = state["consecutive_runs"]
        if runs < 3 or not state["due"]:
            return False

        subject = f"JobRadar: {waiting} postings waiting to be scored"
        message = (
            f"The latest discovery run deferred {waiting} scoring candidates.\n"
            f"Gemini errors or paused after repeated errors: {provider_waiting}.\n"
            f"Scoring budget reached: {budget_waiting}.\n"
            f"Runs with deferrals: {runs} since {state['first_seen_at']} UTC.\n\n"
            "These are counts from discovery runs. JobRadar retries eligible postings "
            "when their sources surface them again."
        )
        await sender.send(Digest(subject=subject, text=message, html=f"<pre>{escape(message)}</pre>"), recipient)
        await connection.execute(
            "UPDATE scoring_backlog_alert SET last_alert_at = CURRENT_TIMESTAMP WHERE id = 1"
        )
        await connection.commit()
        return True
