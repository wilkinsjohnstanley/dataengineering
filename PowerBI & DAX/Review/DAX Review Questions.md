# DAX Review Questions

A set of questions covering the key ideas from the DAX notes. Being able to answer these — in our own words, not by quoting the notes — is a good sign the material has landed.

---

## Aggregation

1. What does it mean that DAX aggregations "respect the current filter context"? Why does the same measure return different numbers in different cells of a visual?

2. What's the difference between `SUM` and `SUMX`? Give an example of a calculation that requires `SUMX` and explain why `SUM` can't do it.


3. When would we use `COUNTROWS` over `COUNT`? When would we use `DISTINCTCOUNT` instead of either?

---

## Statistics

1. Why might the median be a more useful summary than the mean? Give a scenario where reporting the mean would be misleading.
(This one isn't clear based only on the notes, can you make an educated inference?)

2. What's the practical difference between `STDEV.P` and `STDEV.S`? Which one is the right default for typical business reporting, and why?

3. What does `PERCENTILE.INC(Sales[Amount], 0.9)` return, and how would we describe that number in plain English to a stakeholder?

4. Why is `GEOMEAN` the right function for averaging growth rates, while `AVERAGE` is the right function for averaging dollar amounts?

5. In this measure, what is `ALL(Customers)` doing, and what would happen if we removed it?

    ```dax
    Customer Rank = RANKX(ALL(Customers), [Total Sales])
    ```

---

## CALCULATE

10. What makes `CALCULATE` unique among DAX functions? What can it do that no other function can?

11. Describe the three things a filter argument inside `CALCULATE` can do to the existing filter context.

12. If a visual is already filtered to `Products[Category] = "Helmets"`, what does the following measure return, and why?

    ```dax
    Bike Sales = CALCULATE(SUM(Sales[Amount]), Products[Category] = "Bikes")
    ```

13. What's the difference between `ALL(Products)` and `ALLEXCEPT(Products, Products[Category])`? When would we reach for one over the other?

14. Walk through the percent-of-total pattern. Why does the denominator need `ALL`, and what would the measure return without it?

    ```dax
    % of All Products =
    DIVIDE(
        [Total Sales],
        CALCULATE([Total Sales], ALL(Products))
    )
    ```

15. What is context transition, and why does it explain why measures "just work" when used inside an iterator like `SUMX`?
