# Santas Tannenfabrik

A static browser game served from `index.html`.

## Local development

```bash
python3 -m http.server 4173
```

Open `http://localhost:4173/`.

## CI/CD

GitHub Actions validates the static files and performs an HTTP smoke test for every push and pull request.
Successful pushes to `main` are deployed to GitHub Pages.

`MVP.html` remains available as a compatibility entry point and redirects to `index.html`.