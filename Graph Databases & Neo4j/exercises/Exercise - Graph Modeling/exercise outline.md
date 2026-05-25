# Modeling Exercise: From Tables to Graph

## Goal
In this exercise, you'll take a denormalized job-market dataset and design a graph model for it. You'll need to extract entities from flat rows, deduplicate them using `MERGE`, and extend your graph with a second file.

## Domain
A tech job board. You'll work with one CSV of job postings and one CSV of applicants and their applications.

## Provided Data

**`postings.csv`** — one row per job listing
- `posting_id`
- `job_title`
- `posted_date`
- `salary_min`
- `salary_max`
- `company_name`
- `company_industry`
- `city`
- `state`
- `country`
- `required_skills` (pipe-separated)

**`applicants.csv`** — one row per application
- `applicant_name`
- `applicant_email`
- `posting_id`
- `applied_date`
- `applicant_skills` (pipe-separated)
- `years_experience`
- `status`

## Things to Watch For
- Multiple entity types are hidden inside each `postings.csv` row (job, company, location, skills) — you'll need to tease them apart
- Heavy duplication across rows — `MERGE` is essential
- A pipe-separated list column that needs splitting
- Hierarchical location: should these be nested nodes, or flat properties?
- Applications: a relationship with properties, or their own nodes?
- Skills must deduplicate across both files

## Exercise Steps
1. Inspect `postings.csv` and identify the distinct entity types hiding inside a single row
2. Decide which entities become nodes, which become relationships, and which become properties — write this down before touching code
3. Handle the `required_skills` column: determine how Skills should be modeled and how you'll split the pipe-separated values
4. Write a Python script that loads `postings.csv` into Neo4j using `MERGE` on each entity type
5. Run your loader and verify the graph looks correct with a few exploratory Cypher queries
6. Look at `applicants.csv` and decide how to extend your model — pay particular attention to whether an application is a relationship, a node, or both
7. Write a Python script that loads `applicants.csv`, ensuring Skills deduplicate across both files
8. Run the validation queries at the bottom of this document to confirm your model supports them cleanly

## Validation Queries
These are spot-checks to confirm your graph is wired up correctly — not analysis exercises. Each one has a hint pointing you at the shape of the query.

**Node counts look reasonable**
Confirm you don't have duplicate nodes for the same company, skill, or location. A `COUNT` with a `MATCH` on each label is enough.
> Hint: `MATCH (n:Company) RETURN count(n)`

**Skills connect to the right things**
Pick one skill by name and check what it's connected to. You should see both job postings and applicants hanging off it.
> Hint: `MATCH (s:Skill {name: '...'})--(n) RETURN labels(n), count(n)`

**A posting has all its required skills**
Pick one `posting_id` from the CSV and confirm the correct number of skill relationships exist on that job node.
> Hint: `MATCH (j:Job {postingId: '...'})--(s:Skill) RETURN s.name`

**An applicant is linked to their application**
Pick one email from the CSV and traverse from the applicant to the job they applied for. Confirm `applied_date` and `status` are accessible somewhere on the path.
> Hint: `MATCH path = (a:Applicant {email: '...'})-[*1..2]-(j:Job) RETURN path`
