package com.example;


import java.util.List;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.ConfigurableApplicationContext;

@SpringBootApplication
public class Main {
    public static void main(String[] args) {
        ConfigurableApplicationContext ac = SpringApplication.run(Main.class, args);

        PersonService service = ac.getBean(PersonService.class);

        List<Person> aliceFriends = service.getFriends("Alice");
        for (Person person : aliceFriends) {
            System.out.println(person.getName());
        }
    }
}