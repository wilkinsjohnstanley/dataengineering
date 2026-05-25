"""
Generate the two CSV files for the job-board modeling exercise.

Produces:
  - postings.csv   (~100 rows, one per job posting)
  - applicants.csv (~100 rows, one per application)

Deterministic output: uses a fixed random seed so the dataset is the same
every time the script runs.

Usage:
    python generate_data.py
"""

import csv
import random
from datetime import date, timedelta

random.seed(42)

# ---------- Reference data ----------

COMPANIES = [
    ("Northwind Analytics",     "Data & Analytics"),
    ("Helios Robotics",         "Hardware"),
    ("Fernwood Health",         "Healthcare"),
    ("Blue Harbor Financial",   "Finance"),
    ("Quill & Ink Publishing",  "Media"),
    ("Ironside Security",       "Cybersecurity"),
    ("Greenfield Logistics",    "Logistics"),
    ("Mosaic Retail",           "Retail"),
    ("Polaris Aerospace",       "Aerospace"),
    ("Tidepool Games",          "Gaming"),
    ("Cobalt Cloud",            "Cloud Infrastructure"),
    ("Meridian Biotech",        "Biotech"),
]

LOCATIONS = [
    ("Austin",        "TX", "USA"),
    ("Seattle",       "WA", "USA"),
    ("Boston",        "MA", "USA"),
    ("New York",      "NY", "USA"),
    ("San Francisco", "CA", "USA"),
    ("Denver",        "CO", "USA"),
    ("Chicago",       "IL", "USA"),
    ("Toronto",       "ON", "Canada"),
    ("Vancouver",     "BC", "Canada"),
    ("London",        "England", "UK"),
]

JOB_TITLES = [
    "Software Engineer",
    "Senior Software Engineer",
    "Data Engineer",
    "Data Scientist",
    "Machine Learning Engineer",
    "Backend Engineer",
    "Frontend Engineer",
    "DevOps Engineer",
    "Site Reliability Engineer",
    "Security Engineer",
    "Database Administrator",
    "Engineering Manager",
]

SKILLS = [
    "python", "java", "go", "rust", "javascript", "typescript",
    "postgres", "mysql", "mongodb", "redis", "neo4j",
    "aws", "gcp", "azure", "kubernetes", "docker", "terraform",
    "react", "vue", "graphql",
    "pandas", "spark", "kafka", "airflow",
    "pytorch", "tensorflow", "scikit-learn",
    "linux", "git",
]

# Skills tend to cluster by job family — pick from these pools
SKILL_POOLS = {
    "Software Engineer":           ["python", "java", "go", "javascript", "typescript", "postgres", "redis", "docker", "git", "linux"],
    "Senior Software Engineer":    ["python", "java", "go", "rust", "postgres", "kubernetes", "docker", "aws", "git", "linux"],
    "Data Engineer":               ["python", "spark", "kafka", "airflow", "postgres", "aws", "gcp", "pandas", "docker", "git"],
    "Data Scientist":              ["python", "pandas", "scikit-learn", "pytorch", "tensorflow", "postgres", "spark", "git"],
    "Machine Learning Engineer":   ["python", "pytorch", "tensorflow", "scikit-learn", "aws", "kubernetes", "docker", "spark", "git"],
    "Backend Engineer":            ["python", "java", "go", "postgres", "redis", "mongodb", "graphql", "docker", "kubernetes", "git"],
    "Frontend Engineer":           ["javascript", "typescript", "react", "vue", "graphql", "git"],
    "DevOps Engineer":             ["aws", "gcp", "azure", "kubernetes", "docker", "terraform", "linux", "python", "git"],
    "Site Reliability Engineer":   ["aws", "kubernetes", "docker", "terraform", "linux", "python", "go", "postgres", "git"],
    "Security Engineer":           ["python", "linux", "aws", "kubernetes", "docker", "git"],
    "Database Administrator":      ["postgres", "mysql", "mongodb", "redis", "linux", "aws", "git"],
    "Engineering Manager":         ["python", "java", "aws", "kubernetes", "postgres", "git"],
}

STATUSES = ["applied", "interviewing", "offered", "rejected", "withdrawn"]
STATUS_WEIGHTS = [0.55, 0.20, 0.05, 0.15, 0.05]

FIRST_NAMES = [
    "Avery", "Bailey", "Cameron", "Dakota", "Ellis", "Finley", "Gray",
    "Harper", "Indigo", "Jordan", "Kai", "Logan", "Morgan", "Nico",
    "Oakley", "Parker", "Quinn", "Riley", "Sage", "Taylor", "Umi",
    "Vega", "Wren", "Xan", "Yael", "Zion",
]
LAST_NAMES = [
    "Chen", "Patel", "Garcia", "Okafor", "Singh", "Nguyen", "Rossi",
    "Kowalski", "Ahmed", "Silva", "Kim", "Fischer", "Dubois", "Novak",
    "Petrov", "Tanaka", "Mbeki", "Larsson", "Olsen", "Reyes",
]

# ---------- Generation ----------

def random_date(start: date, end: date) -> date:
    delta = (end - start).days
    return start + timedelta(days=random.randint(0, delta))


def salary_range(title: str) -> tuple[int, int]:
    base_by_title = {
        "Software Engineer":         110_000,
        "Senior Software Engineer":  160_000,
        "Data Engineer":             130_000,
        "Data Scientist":            140_000,
        "Machine Learning Engineer": 160_000,
        "Backend Engineer":          130_000,
        "Frontend Engineer":         120_000,
        "DevOps Engineer":           140_000,
        "Site Reliability Engineer": 150_000,
        "Security Engineer":         150_000,
        "Database Administrator":    120_000,
        "Engineering Manager":       190_000,
    }
    base = base_by_title[title]
    jitter = random.randint(-15_000, 15_000)
    lo = base + jitter
    hi = lo + random.randint(20_000, 45_000)
    return lo, hi


def generate_postings(n: int) -> list[dict]:
    postings = []
    start = date(2025, 1, 1)
    end = date(2026, 4, 1)

    for i in range(1, n + 1):
        title = random.choice(JOB_TITLES)
        company, industry = random.choice(COMPANIES)
        city, state, country = random.choice(LOCATIONS)
        lo, hi = salary_range(title)

        pool = SKILL_POOLS[title]
        k = random.randint(3, 6)
        skills = random.sample(pool, min(k, len(pool)))

        postings.append({
            "posting_id":       f"P{i:04d}",
            "job_title":        title,
            "posted_date":      random_date(start, end).isoformat(),
            "salary_min":       lo,
            "salary_max":       hi,
            "company_name":     company,
            "company_industry": industry,
            "city":             city,
            "state":            state,
            "country":          country,
            "required_skills":  "|".join(skills),
        })
    return postings


def generate_applicants(postings: list[dict], n: int) -> list[dict]:
    # Build a small pool of applicants; each can apply to multiple jobs
    pool_size = max(25, n // 3)
    applicant_pool = []
    for _ in range(pool_size):
        first = random.choice(FIRST_NAMES)
        last = random.choice(LAST_NAMES)
        name = f"{first} {last}"
        email = f"{first.lower()}.{last.lower()}@example.com"
        years = random.choices(
            [1, 2, 3, 5, 7, 10, 15],
            weights=[10, 15, 20, 25, 15, 10, 5],
        )[0]
        # Give each applicant a coherent skill set from 1-2 job families
        families = random.sample(list(SKILL_POOLS.keys()), 2)
        combined = set(SKILL_POOLS[families[0]]) | set(SKILL_POOLS[families[1]])
        size = random.randint(4, 8)
        skills = random.sample(sorted(combined), min(size, len(combined)))
        applicant_pool.append({
            "name": name,
            "email": email,
            "years": years,
            "skills": skills,
        })

    applications = []
    start = date(2025, 2, 1)
    end = date(2026, 4, 10)

    for _ in range(n):
        applicant = random.choice(applicant_pool)
        posting = random.choice(postings)
        status = random.choices(STATUSES, weights=STATUS_WEIGHTS)[0]

        applications.append({
            "applicant_name":   applicant["name"],
            "applicant_email":  applicant["email"],
            "posting_id":       posting["posting_id"],
            "applied_date":     random_date(start, end).isoformat(),
            "applicant_skills": "|".join(applicant["skills"]),
            "years_experience": applicant["years"],
            "status":           status,
        })
    return applications


def write_csv(path: str, rows: list[dict]) -> None:
    with open(path, "w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
        writer.writeheader()
        writer.writerows(rows)


def main() -> None:
    postings = generate_postings(100)
    applicants = generate_applicants(postings, 100)

    write_csv("postings.csv", postings)
    write_csv("applicants.csv", applicants)

    print(f"Wrote postings.csv   ({len(postings)} rows)")
    print(f"Wrote applicants.csv ({len(applicants)} rows)")


if __name__ == "__main__":
    main()
