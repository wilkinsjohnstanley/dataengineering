package com.example;


import org.springframework.stereotype.Service;
import java.util.List;

@Service
public class PersonService {

    private final PersonRepository repo;

    public PersonService(PersonRepository repo) {
        this.repo = repo;
    }

    public Person create(String name, int age, String city) {
        return repo.save(new Person(name, age, city));
    }

    public List<Person> getByCity(String city) {
        return repo.findByCity(city);
    }

    public List<Person> getFriends(String name) {
        return repo.findFriendsOf(name);
    }
}