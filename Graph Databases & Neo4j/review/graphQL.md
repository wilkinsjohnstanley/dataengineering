# GraphQL
I have provided this review doc for you to take a look at, but this is a graphdb that we haven't studied. We have worked with Neo4j, and that's the thing you should know. If you wanted to have a look at the sort of questions that get asked by QC, see below...


## GraphQL Practicals

* **Given the following table 'employees'...**

  | id | firstName | lastName | salary | dept |
  | -- | --------- | -------- | ------ | ---- |
  | 1  | Michael   | Scott    | 65     | Sales|
  | 2  | Dwight    | Schrute  | 75     | Sales|
  | 3  | Toby      | Flenderson| 80    | HR  |
  | 4  | Jim       | Halpert  | 90     | Sales|
  | 5  | Oscar     | Martinez | 90     | Accounting |
  | 6  | Angela    | Martin   | 75     | Accounting |
  | 7  | Kevin     | Malone   | 70     | Accounting |
  | 8  | Holly     | Flax     | 60     | HR |
  | 9  | Creed     | Branton  | 70     | Quality Assurance |

  * **Write a GraphQL query to find employees with a salary over 75**
    * `employees(where: {salary: {_gt: 75}})`
  * **Write a GraphQL query to find employees whose first name contains an 'e' or whose last name begins with any letter after 'S'**
    * `employees(where: {_or: [{firstName: {_regex: "(?i)e"}}, {lastName: { _gt: "S"}}})`
  * **Write a GraphQL query to find the first name of all employees who do not work in accounting**
    * `firstName(where: {dept: {_ne: "accounting"}})`
  * **Write a GraphQL query to find the average salary of all employees whose last name contains an 'M'**
    * `aggregateSalary {intSalaryAvg(where: {lastName: {_regex: "(?i)m"}})`
  * **Write a GraphQL query to find the highest paid salesperson**
    * `aggregateEmployee{intSalaryMax}`
  * **Remove all members of accounting from the database**
    * `mutation DeleteObject{deleteEmployee(input: {dept: {_eq: "accounting"}})}`

* **How would you add a directive to the graphQL query below to _not_ show the friends if they don't have any?**

    ```javascript
    query Hero($episode: Episode, $withFriends: Boolean!) {
      hero(episode: $episode) {
        name
        friends {
          name
        }
      }
    }
    ```

  * Answer: change line 4: `friends  @include(if: $withFriends)`

## GraphQL Conceptual Questions

### Critical

[Back to top](#unit-graphql)

* **What is GraphQL?**
  * A _query language_ and server-side runtime for application programming interfaces (APIs) that prioritizes giving clients exactly the data they request and no more.
  * **What are some benefits of GraphQL?**
    * _Flexibility_: Clients can define the structure of the data they need
    * _Reduced over/under fetching_: request only the data you need
    * *Platform Agnostic*
    * _Better performance_: reduces number of requests made to the server
    * _Easy to change/maintain_: can simply add new fields without having to worry about affecting the programming

* **List some of the differences between GraphQL and REST?**

  | GraphQL | REST |
  | ---- | ----- |
  | application layer server-side tech for executing queries | software architectural style |
  | organized in terms of schema | organized in terms of endpoint |
  | development speed fast | development speed slow |

### Important

[Back to top](#unit-graphql)

* **GraphQL Types?**
  * _Object_: contains a collection of fields, each of which has its own type.
  * _Query_: defines all of the top-level entry points for queries that clients execute against the server for read operations.
  * _Mutation_: defines entry points for write operations.
  * _Union_: abstract GraphQL type that enable a schema field to return one of multiple object types.
  * _Interface_: same as Union EXCEPT it also exposes a certain set of fields that a type must include to implement the interface.

* **What are directives in GraphQL?**
  * They get you out of situations where you otherwise would need to do string manipulation to add and remove fields in your query.
  * `@skip(if: Boolean)`: Skips the field if the argument is `true`.
  * `@include(if: Boolean)`: Only include the field in the result if the argument is `true`.

* **What is the difference between a Query and a Mutation?**
  * _Query_: executed in parallel, for read operations
  * _Mutation_: run in series (one after the other), for write operations

### Regular

[Back to top](#unit-graphql)

* **What are arguments in GraphQL?**
  * They allow you to change the data that comes back in the response (EX: change meters to feet)
  * Can pass an argument on every field in the query instead of having to make multiple calls

* **What is an Aliases in GraphQL?**
  * It lets you rename the result of a field to anything you want.
  * Easier to read the results, less chance of getting conflicted results
