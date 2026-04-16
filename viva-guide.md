# Viva Guide: Employee Management System Architecture

This document answers how each implemented technology maps to the system, which is crucial for defending your project during a college viva examination.

## 1. Project Overview & Architecture
This project follows an established **MVC (Model-View-Controller) / N-Tier** architectural pattern for Java Enterprise.
- **Presentation Layer (View):** JSP + CSS Bootstrap.
- **Controller Layer:** Java Servlets.
- **Business Layer:** Enterprise Java Beans (EJB) handling REST APIs and Business Logic.
- **Data Access Layer:** Hibernate (ORM) over JPA managing MySQL.

---

## 2. Explanation of Core Technologies

### **Servlet** (`EmployeeController.java`, `AuthController.java`)
- **What it does:** Servlets act as the bridge between the HTTP requests made by the user's browser, and the backend Java logic. 
- **Relation to Project:** 
  - The `AuthController` handles the `POST /login` request, verifies credentials, and generates an `HttpSession`.
  - The `EmployeeController` intercepts URL mappings like `/employee/dashboard` or `/employee/list`, retrieves data using EJBs, binds data via `req.setAttribute()`, and forwards the request to the `employee-list.jsp` using a `RequestDispatcher`.

### **Hibernate / JPA** (`Employee.java`, `persistence.xml`)
- **What it does:** Hibernate is an Object-Relational Mapping (ORM) tool. It eliminates the need for manual JDBC SQL queries (`SELECT`, `INSERT`).
- **Relation to Project:** 
  - Using `@Entity` on the `Employee.java` class allows Hibernate to automatically create the table `employees`.
  - JPA's `EntityManager` handles operations like `em.persist(employee)` to insert data, and `em.find()` to fetch data, avoiding any standard `.sql` script mapping.

### **JNDI (Java Naming and Directory Interface)**
- **What it does:** JNDI acts like a phonebook for server administration. Instead of hard-coding the database password, username and DB URL in our Java app, we configure them securely in the Web Server (WildFly).
- **Relation to Project:** 
  - In `persistence.xml`, the setting `<jta-data-source>java:/EmployeeDS</jta-data-source>` tells the application to ask the wildfly server for the database connection pool labeled "EmployeeDS". 
  - This drastically increases security and scalability.

### **EJB (Enterprise Java Beans)** (`EmployeeService.java`)
- **What it does:** EJBs represent the business logic container. They are highly scalable transaction managers.
- **Relation to Project:** 
  - By annotating `EmployeeService` with `@Stateless`, we instructed the Java EE container to automatically handle connection pooling, rollback transactions upon error, and perform thread-safe executions.
  - The `@Singleton @Startup` logic is used in `DataInitializer.java` to boot up the system safely and inject default rows (the Admin user).
  - The Servlet uses `@EJB private EmployeeService employeeService;` to inject the bean.

### **REST API (JAX-RS)** (`EmployeeResource.java`)
- **What it does:** A web service interface standard that conforms to REpresentational State Transfer constraints. It uses JSON over HTTP rather than direct HTML pages.
- **Relation to Project:**
  - The `EmployeeResource` defines methods with `@GET` and `@POST`, allowing other systems (like maybe an Android app or a Node JS frontend you mentioned as optional) to fetch the employee database through a clean JSON array string.
  - The `@Produces(MediaType.APPLICATION_JSON)` automatically converts our list of Java `Employee` objects directly into JSON text strings.

---

## 3. Important Concepts Covered
- **HttpSession Management**: Found in `AuthController`, it's vital for securing web pages so users can't navigate to `/dashboard` directly without logging in.
- **CRUD Operations**: Handled elegantly via `EntityManager` (persist, merge, find, remove).
- **Responsiveness**: Used Bootstrap to provide dynamic flex-box layouts suited for Mobile phones.
