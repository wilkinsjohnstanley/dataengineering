###########################################################
########## SQL Lab: Set Operations (UNION, INTERSECT, #####
##########          EXCEPT, UNION ALL)               ######
########## Theme: University Course Enrollment       ######
###########################################################


###########################################################
################## CREATE FRESH DATABASE ##################
###########################################################
DROP DATABASE IF EXISTS university_lab;
CREATE DATABASE university_lab;

USE university_lab;


CREATE TABLE departments
(
    dept_id         INT NOT NULL,
    dept_name       VARCHAR(100),
    CONSTRAINT departments_pk PRIMARY KEY (dept_id)
);

CREATE TABLE courses
(
    course_id       INT NOT NULL,
    course_name     VARCHAR(200),
    dept_id         INT NOT NULL,
    semester        VARCHAR(20),
    CONSTRAINT courses_pk PRIMARY KEY (course_id),
    CONSTRAINT courses_departments_fk FOREIGN KEY (dept_id) REFERENCES departments (dept_id)
);

CREATE TABLE students
(
    student_id      INT NOT NULL,
    first_name      VARCHAR(100),
    last_name       VARCHAR(100),
    major_dept_id   INT NOT NULL,
    CONSTRAINT students_pk PRIMARY KEY (student_id),
    CONSTRAINT students_departments_fk FOREIGN KEY (major_dept_id) REFERENCES departments (dept_id)
);

CREATE TABLE enrollments
(
    enrollment_id   INT AUTO_INCREMENT,
    student_id      INT NOT NULL,
    course_id       INT NOT NULL,
    CONSTRAINT enrollments_pk PRIMARY KEY (enrollment_id),
    CONSTRAINT enrollments_students_fk FOREIGN KEY (student_id) REFERENCES students (student_id),
    CONSTRAINT enrollments_courses_fk FOREIGN KEY (course_id) REFERENCES courses (course_id)
);


###########################################################
################# POPULATE FRESH DATABASE #################
###########################################################

INSERT INTO departments (dept_id, dept_name) VALUES
(1, 'Computer Science'),
(2, 'Biology'),
(3, 'Mathematics'),
(4, 'English');

INSERT INTO courses (course_id, course_name, dept_id, semester) VALUES
(301, 'Intro to Programming',  1, 'Fall 2025'),
(302, 'Data Structures',       1, 'Fall 2025'),
(303, 'Cell Biology',          2, 'Fall 2025'),
(304, 'Genetics',              2, 'Fall 2025'),
(305, 'Calculus I',            3, 'Fall 2025'),
(306, 'Linear Algebra',        3, 'Fall 2025'),
(307, 'Creative Writing',      4, 'Fall 2025'),
(308, 'Intro to Programming',  1, 'Spring 2026');

INSERT INTO students (student_id, first_name, last_name, major_dept_id) VALUES
(1, 'Ana',    'Rivera',   1),
(2, 'Brian',  'Chen',     2),
(3, 'Carla',  'Davis',    1),
(4, 'David',  'Kim',      3),
(5, 'Elena',  'Foster',   4),
(6, 'Frank',  'Nguyen',   2),
(7, 'Grace',  'Miller',   3);

INSERT INTO enrollments (student_id, course_id) VALUES
# Ana - CS major taking CS + Calc
(1, 301), (1, 302), (1, 305),
# Brian - Bio major taking Bio + Creative Writing
(2, 303), (2, 304), (2, 307),
# Carla - CS major taking CS + Genetics
(3, 301), (3, 304),
# David - Math major taking Math + Programming
(4, 305), (4, 306), (4, 301),
# Elena - English major taking Writing + Cell Bio
(5, 307), (5, 303),
# Frank - Bio major taking Bio + Linear Algebra
(6, 303), (6, 304), (6, 306),
# Grace - Math major taking Math + Spring Programming
(7, 305), (7, 306), (7, 308);


###########################################################
################### GUIDED EXAMPLES #######################
###########################################################

# UNION removes duplicates. This combines the roster of
# Intro to Programming (Fall) and Cell Biology into one list.
SELECT s.first_name, s.last_name
FROM students s
JOIN enrollments e ON s.student_id = e.student_id
WHERE e.course_id = 301
UNION
SELECT s.first_name, s.last_name
FROM students s
JOIN enrollments e ON s.student_id = e.student_id
WHERE e.course_id = 303;

# UNION ALL keeps duplicates. Compare the row count to the
# query above — any student in BOTH courses appears twice.
SELECT s.first_name, s.last_name
FROM students s
JOIN enrollments e ON s.student_id = e.student_id
WHERE e.course_id = 301
UNION ALL
SELECT s.first_name, s.last_name
FROM students s
JOIN enrollments e ON s.student_id = e.student_id
WHERE e.course_id = 303;


###########################################################
##################### EXERCISES ###########################
###########################################################

# 1. UNION
#    Combine the list of students enrolled in Calculus I
#    with the list of students enrolled in Linear Algebra.
#    No duplicates.

# 2. UNION ALL
#    Same as above, but keep duplicates.
#    Which students appear twice, and why?

# 3. INTERSECT
#    Find students who are enrolled in BOTH Genetics
#    and Cell Biology.

# 4. EXCEPT
#    Find students enrolled in Cell Biology who are
#    NOT enrolled in Genetics.

# 5. UNION with different tables
#    The department heads want a directory that lists
#    all course names and all department names together
#    in one column called "name", with a second column
#    called "type" that says either 'Course' or 'Department'.

# 6. INTERSECT across semesters
#    Find students who are taking Intro to Programming
#    in BOTH Fall 2025 and Spring 2026.

# 7. EXCEPT for eligibility
#    The Biology department wants to email students enrolled
#    in at least one Bio course who are NOT Biology majors.
#    Find those students.

# 8. Put it together
#    Get a list of students who are enrolled in a Math
#    department course OR a CS department course, but
#    are NOT enrolled in any English department course.
#    (Hint: use UNION and EXCEPT together.)