# Competency: Python Core

## Units

* [Agile for Developers](../units/agile-for-developers.md)
* [Git - Fundamentals](../units/git.md)
* [Python - Fundamentals](../units/python.md)

## Practicals

* **What will be the output of the following code?**

    ```python
    x = lambda a : a + 5
    print(x(3))
    ```

  * Ans: `8`

* **What will be the output of the following code?**

    ```python
    x = lambda a, b, c : a + b - c
    print(x(3 ,2, 1))
    ```

  * Ans: `4` because `a` will be equal to 3, `b` will be equal to 2, and `c` will be equal to 1. Hence `3 + 2 - 1 = 4`

* **What would be the output of the following code?**

    ```python
    a = "apple"
    it = iter(a)
    print(next(it))
    print(next(it))
    print(next(it))
    ```

  * Ans: a newline p newline p. We iterate over a and go to the next character 3 times while printing each character out and adding a new line

* **How would you get the current date and time?**

    ```python
    import datetime
    a = datetime.datetime.now()
    ```

* **How to interact with the operating system?**

    ```python
    import os
    os.makedirs("z:\\hello")
    ```

* **Is there any way to directly run operating system commands?**
  * We can run operating system commands directly by importing the subprocess module

    ```python
    import subprocess
    subprocess.run(["ls", "-l"])
    ```

  * We are importing the subprocess module and running the ls -l command which will list out all the files and directories with detailed information such as permissions, size, file owner etc.
  * **When to use this vs using os module?**
    * This is more flexible and we can get the `stdout`, `stderr`, and better error handling etc.

* **If we only wanted to get the string `hello` from `hello world` what would the slicing syntax look like? Assume `a = "hello world"`**
  * `print(a[:5])`
  * `print(a[0:5])`

* **Given `a = [0,53,457,94873,12,7,8]`, if we were to do `print(a[4:6])` what would be the output? Why?**
  * [12,7]
  * 4 will start at the 4th indexed item, which is 12. 6 will stop at the 5th indexed item, which is 7

* **What would be the individual categories of the slice? `[x:y:z]`**
  * x: start
  * y: stop
  * z: step

* **What would be the output of the following code?**

  ```python
  import re

  matches = re.match(r'like', 'I like apples and oranges.')
  print(matches)

  ```
  * Output: **`None`**
  * The output is `None` because the string does not start with the word **like**. 
  * The **`re.match()`** function checks for a match only at the beginning of the string, and since the string starts with **I**, it does not find a match.


* **What is the output of the following for loop?**

  ```python
  for i in 'Jerry':
      if i == 'r':
          pass
        
      print(i, end=", ")
  ```
  * Output: **`J, e, r, r, y,`** 
  * The pass statement in python does not do anything and therefore all the characters of string is printed with comma(,) at last of each character.

* **Predict the output of the following code.**

  ```python
  a = 10
  b = 4
  c = 0
  if a | b:
      if a ^ b:
          if a or b:
              print("Hi-World")
  else:
      print("Hello-World")
  ```
  * Output: **`Hi-World`**

* **Predict the output of the below code.**

  ```python
  for num in range(8, 12):
    for i in range(2, num):
        if num%i == 0:
            print(num, end=" ")
            break
  ```
  * Output: **`8 9 10`**

* **Predict the output of the following while loop code after removing the errors, if any.**

  ```python
  i = 2
  while True:
      if i%5 == 0:
          break
      print(i)
  
      i + = 1
  ```
  * First It will generate the `Error` because of the spaces between `+` and `=` in last line of code.
  * After removing the whitespaces, it will print **`2 3 4`** each element in new line. 

* **What will be the output of below code?**

  ```python
  n=8
  c=2

  while(n):

      if(n>5):
          c=c+n-1
          n=n-1

      else:
          break

  print(n)
  print(c)

  ```
  * Output: **`n=5, c=20`**

* **Odd one out: Which of the below code will give different output from others?**

  &emsp;a) for i in [0,1,2,3,4,5]:  
  &emsp;&emsp;&emsp; print(i)  
  &emsp;b) for i in [0,1,2,3,4]:  
  &emsp;&emsp;&emsp; print(i)  
  &emsp;c) for i in range(0,5):  
  &emsp;&emsp;&emsp; print(i)  
  &emsp;d) for i in range(0,5,1):  
  &emsp;&emsp;&emsp; print(i)  

  * Output: **`option a`**
  * Every option except a) gives output as 0 1 2 3 4, but a) option code gives output as 0 1 2 3 4 5.

* **How many times will the loop run?**

  ```python
  i=2
  while i:
      i=i-1 
  ```
  * Output: **`2`** times

* **What is the output of the following code?**

  ```python
  class Student:
      name= "Henry"
      age =22
      def __init__(self, name, age):
          self.name= name
          self.age =age
          
      def show(current):
          print(current.name, end =" ")
          print(current.age)

  obj = Student("James", 23)
  obj.show()
  ```
  * Output: **`James 23`** because both the print statements inside show() method is pointing to the current instance of a class, using current parameter.

* **Predict the output of the given code.**

  ```python
  class Student:
      name = "Henry"
      age = 22
      def __init__(self, name, age):
          self.name= name
          self.age =age
          
      def show():
          print(self.name, end =" ")
          print(Student.age)
  obj = Student("James", 23)
  obj.show()
  ```
  * Output: The above code will generate **`TypeError`** as no parameter is being passed to show() method. 
  * Adding `self` in the show() method definition will resolve the problem.

