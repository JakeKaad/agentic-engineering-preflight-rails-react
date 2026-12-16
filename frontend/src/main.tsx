import React from "react";
import ReactDOM from "react-dom/client";
import "./styles.css";

const PREFLIGHT_KEY = "WOVEN-PREFLIGHT-GREEN";
const RETURN_URL = "https://scenarios.woventeams.com/preflight/passed?key=WOVEN-PREFLIGHT-GREEN";

type Health = {
  status: string;
  database: string;
};

function App() {
  const [health, setHealth] = React.useState<Health | null>(null);
  const [error, setError] = React.useState<string | null>(null);
  const [copied, setCopied] = React.useState(false);

  const copyKey = () => {
    void navigator.clipboard.writeText(PREFLIGHT_KEY).then(() => setCopied(true));
  };

  React.useEffect(() => {
    fetch("/api/v1/health/db")
      .then((response) => {
        if (!response.ok) throw new Error(`HTTP ${response.status}`);
        return response.json() as Promise<Health>;
      })
      .then(setHealth)
      .catch((reason: unknown) =>
        setError(reason instanceof Error ? reason.message : "Unknown error"),
      );
  }, []);

  return (
    <main>
      <section>
        <p className="eyebrow">Rails + React environment preflight</p>
        <h1>{health ? "✅ Stack is up" : error ? "Stack check failed" : "Checking stack…"}</h1>
        {health && <p className="status">database: {health.database}</p>}
        {health && (
          <div className="preflight-key">
            <p>Your pre-flight key:</p>
            <div className="key-row">
              <code className="key">{PREFLIGHT_KEY}</code>
              <button type="button" className="copy" onClick={copyKey}>
                {copied ? "Copied" : "Copy"}
              </button>
            </div>
            <a className="return-link" href={RETURN_URL} target="_blank" rel="noreferrer">
              Return to Woven to unlock your assessment
            </a>
            <p className="detail">
              {"If the link doesn't unlock it, paste the key into your Woven Getting Started page."}
            </p>
          </div>
        )}
        {error && <p className="error">{error}</p>}
        <p className="detail">
          This page reached Rails through Vite, and Rails completed a real PostgreSQL round trip.
        </p>
      </section>
    </main>
  );
}

ReactDOM.createRoot(document.getElementById("root")!).render(
  <React.StrictMode>
    <App />
  </React.StrictMode>,
);
