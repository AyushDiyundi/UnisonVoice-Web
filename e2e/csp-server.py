"""Local server that sends the same Content-Security-Policy as Netlify,
so the demo pages can be checked for policy violations. Usage:
    python e2e/csp-server.py [port]
Serves deploy/site from the repository root."""
import functools
import http.server
import os
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'deploy', 'site')
CSP = ("default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; "
       "style-src 'self' 'unsafe-inline'; font-src 'self'; img-src 'self' data:; "
       "media-src 'self'; connect-src 'self'; frame-ancestors 'self'; "
       "frame-src 'self'; worker-src 'self' blob:; object-src 'none'; base-uri 'self'")


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=os.path.abspath(ROOT), **kwargs)

    def translate_path(self, path):
        translated = super().translate_path(path)
        # App route fallback (what the Netlify/Amplify rewrite does): a path
        # under /app/ that is not a real file serves the app's index.html, so
        # the Flutter engine can read its route from the URL path.
        clean = path.split('?')[0].split('#')[0]
        if clean.startswith('/app') and not os.path.exists(translated):
            return super().translate_path('/app/index.html')
        return translated

    def end_headers(self):
        self.send_header('Content-Security-Policy', CSP)
        self.send_header('X-Robots-Tag', 'noindex')
        self.send_header('X-Content-Type-Options', 'nosniff')
        self.send_header('Referrer-Policy', 'no-referrer')
        super().end_headers()


if __name__ == '__main__':
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8131
    http.server.ThreadingHTTPServer(('127.0.0.1', port), Handler).serve_forever()
