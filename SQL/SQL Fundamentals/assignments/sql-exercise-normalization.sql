###########################################################
########## SQL Lab: Normalize & Migrate ###################
########## Theme: Employee Records        #################
###########################################################
# You've inherited a terrible table. All employee data has
# been crammed into a single flat table with tons of
# repeated data.
#
# Your job: normalize this table into a proper schema,
# then migrate the data into it.
###########################################################


###########################################################
################## CREATE FRESH DATABASE ##################
###########################################################
DROP DATABASE IF EXISTS employee_lab;
CREATE DATABASE employee_lab;

USE employee_lab;


###########################################################
################# THE MESSY TABLE #########################
###########################################################

CREATE TABLE employee_dump
(
    emp_id          INT NOT NULL,
    first_name      VARCHAR(100),
    last_name       VARCHAR(100),
    email           VARCHAR(200),
    dept_name       VARCHAR(100),
    dept_floor      INT,
    dept_phone      VARCHAR(20),
    address         VARCHAR(200),
    city            VARCHAR(100),
    state           CHAR(2),
    zip             VARCHAR(10),
    salary          DECIMAL(10, 2),
    CONSTRAINT employee_dump_pk PRIMARY KEY (emp_id)
);

INSERT INTO employee_dump VALUES
(1,  'Karen',  'Shaw',     'kshaw@initech.com',     'Engineering',  3, '555-3000', '40 Oak St.',      'Austin',      'TX', '73301', 95000.00),
(2,  'Tom',    'Reeves',   'treeves@initech.com',   'Engineering',  3, '555-3000', '40 Oak St.',      'Austin',      'TX', '73301', 88000.00),
(3,  'Priya',  'Gupta',    'pgupta@initech.com',    'Engineering',  3, '555-3000', '12 Elm Ave.',     'Austin',      'TX', '73301', 102000.00),
(4,  'Marco',  'Diaz',     'mdiaz@initech.com',     'Sales',        1, '555-1000', '88 Pine Rd.',     'Dallas',      'TX', '75201', 72000.00),
(5,  'Nina',   'Okafor',   'nokafor@initech.com',   'Sales',        1, '555-1000', '7 Birch Blvd.',   'Dallas',      'TX', '75201', 68000.00),
(6,  'Sam',    'Torres',   'storres@initech.com',   'Marketing',    2, '555-2000', '88 Pine Rd.',     'Dallas',      'TX', '75201', 77000.00),
(7,  'Jill',   'Nakamura', 'jnakamura@initech.com', 'Marketing',    2, '555-2000', '220 Maple Dr.',   'Denver',      'CO', '80201', 81000.00),
(8,  'Ravi',   'Patel',    'rpatel@initech.com',    'HR',           1, '555-1500', '220 Maple Dr.',   'Denver',      'CO', '80201', 65000.00),
(9,  'Ava',    'Lindgren', 'alindgren@initech.com', 'HR',           1, '555-1500', '15 Cedar Ct.',    'Denver',      'CO', '80201', 63000.00),
(10, 'Derek',  'Wu',       'dwu@initech.com',       'Engineering',  3, '555-3000', '15 Cedar Ct.',    'Denver',      'CO', '80201', 99000.00);


###########################################################
# Take a moment to look at the data:
SELECT * FROM employee_dump;

# Notice the repeated data. For example, every Engineering
# employee has the same dept_floor and dept_phone copied
# on every row. Employees at the same address have that
# address data duplicated too. If Engineering moved to
# floor 4, you'd have to update every Engineering row.
###########################################################


###########################################################
##################### YOUR TASK ###########################
###########################################################

# Normalize this table. Create a proper schema, migrate the
# data using INSERT...SELECT, and verify your results.
#
# Things to consider:
#   - Which columns are repeated across rows?
#   - Which groups of columns "belong together"?
#   - What are the relationships between the groups?
#   - How will you link your new tables back together?
#   - After migrating, can you reconstruct the original
#     data by joining your new tables?
#   - What's easier to update in your new schema that
#     would have been painful in the flat table?