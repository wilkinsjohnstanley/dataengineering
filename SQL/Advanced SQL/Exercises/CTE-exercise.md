# Exercise: Recursive CTEs — Organization Chart

## Background

A company stores its reporting structure in a single `employees` table where each employee has a `manager_id` pointing back to the same table. The CEO has no manager (`NULL`).

Your task is to write a recursive CTE that traverses this hierarchy and produces a complete org chart showing each employee's level in the tree and their full management chain.

---

## Setup

Run the following to create and populate the table:

```sql
CREATE TABLE employees (
    employee_id INT PRIMARY KEY,
    employee_name VARCHAR(100),
    title VARCHAR(100),
    manager_id INT,
    FOREIGN KEY (manager_id) REFERENCES employees(employee_id)
);

INSERT INTO employees VALUES
(1,  'Diana Reeves',    'CEO',                     NULL),
(2,  'Marcus Chen',     'VP Engineering',           1),
(3,  'Sarah Okafor',    'VP Sales',                 1),
(4,  'James Petrov',    'VP Operations',            1),
(5,  'Priya Sharma',    'Engineering Manager',      2),
(6,  'Tom Nguyen',      'Engineering Manager',      2),
(7,  'Lisa Grant',      'Sales Manager',            3),
(8,  'Andre Dubois',    'Sales Manager',            3),
(9,  'Karen Mills',     'Operations Manager',       4),
(10, 'Wei Zhang',       'Senior Developer',         5),
(11, 'Amy Foster',      'Developer',                5),
(12, 'Carlos Ruiz',     'Senior Developer',         6),
(13, 'Nina Johal',      'Developer',                6),
(14, 'Derek Olson',     'Account Executive',        7),
(15, 'Maria Santos',    'Account Executive',        7),
(16, 'Brian Walsh',     'Account Executive',        8),
(17, 'Yuki Tanaka',     'Logistics Coordinator',    9),
(18, 'Sam Patel',       'Logistics Coordinator',    9);
```

---

## Part 1: Build the Org Chart

Write a recursive CTE called `org_chart` that produces the following columns:

- `employee_id`
- `employee_name`
- `title`
- `org_level` — 0 for the CEO, 1 for direct reports, 2 for their reports, etc.
- `management_chain` — a string showing the path from the CEO down, e.g., `Diana Reeves > Marcus Chen > Priya Sharma`

Order the results by `management_chain` so the org chart reads top-down.

**Hint:** The anchor member of the recursive CTE selects the employee with no manager. The recursive member joins back to the CTE to find each employee's direct reports. Build `management_chain` with `CONCAT()` at each level.

### Expected Results

| employee_id | employee_name | title                  | org_level | management_chain                                            |
| ----------- | ------------- | ---------------------- | --------- | ----------------------------------------------------------- |
| 1           | Diana Reeves  | CEO                    | 0         | Diana Reeves                                                |
| 2           | Marcus Chen   | VP Engineering         | 1         | Diana Reeves > Marcus Chen                                  |
| 5           | Priya Sharma  | Engineering Manager    | 2         | Diana Reeves > Marcus Chen > Priya Sharma                   |
| 11          | Amy Foster    | Developer              | 3         | Diana Reeves > Marcus Chen > Priya Sharma > Amy Foster      |
| 10          | Wei Zhang     | Senior Developer       | 3         | Diana Reeves > Marcus Chen > Priya Sharma > Wei Zhang       |
| 6           | Tom Nguyen    | Engineering Manager    | 2         | Diana Reeves > Marcus Chen > Tom Nguyen                     |
| 12          | Carlos Ruiz   | Senior Developer       | 3         | Diana Reeves > Marcus Chen > Tom Nguyen > Carlos Ruiz       |
| 13          | Nina Johal    | Developer              | 3         | Diana Reeves > Marcus Chen > Tom Nguyen > Nina Johal        |
| 4           | James Petrov  | VP Operations          | 1         | Diana Reeves > James Petrov                                 |
| 9           | Karen Mills   | Operations Manager     | 2         | Diana Reeves > James Petrov > Karen Mills                   |
| 18          | Sam Patel     | Logistics Coordinator  | 3         | Diana Reeves > James Petrov > Karen Mills > Sam Patel       |
| 17          | Yuki Tanaka   | Logistics Coordinator  | 3         | Diana Reeves > James Petrov > Karen Mills > Yuki Tanaka     |
| 3           | Sarah Okafor  | VP Sales               | 1         | Diana Reeves > Sarah Okafor                                 |
| 8           | Andre Dubois  | Sales Manager          | 2         | Diana Reeves > Sarah Okafor > Andre Dubois                  |
| 16          | Brian Walsh   | Account Executive      | 3         | Diana Reeves > Sarah Okafor > Andre Dubois > Brian Walsh    |
| 7           | Lisa Grant    | Sales Manager          | 2         | Diana Reeves > Sarah Okafor > Lisa Grant                    |
| 14          | Derek Olson   | Account Executive      | 3         | Diana Reeves > Sarah Okafor > Lisa Grant > Derek Olson      |
| 15          | Maria Santos  | Account Executive      | 3         | Diana Reeves > Sarah Okafor > Lisa Grant > Maria Santos     |

---

## Part 2: Query the Org Chart

Using the same recursive CTE (or a view based on it), write queries to answer:

1. How many employees are at each level of the organization?
2. Who are all the direct and indirect reports under Marcus Chen?
3. Which managers have more than 2 direct reports?