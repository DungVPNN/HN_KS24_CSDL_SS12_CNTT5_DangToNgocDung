
USE StudentDB;

CREATE TABLE Department (
    DeptID CHAR(5) PRIMARY KEY,
    DeptName VARCHAR(50) NOT NULL
);


CREATE TABLE Student (
    StudentID CHAR(6) PRIMARY KEY,
    FullName VARCHAR(50),
    Gender VARCHAR(10),
    BirthDate DATE,
    DeptID CHAR(5),
    FOREIGN KEY (DeptID) REFERENCES Department(DeptID)
);


CREATE TABLE Course (
    CourseID CHAR(6) PRIMARY KEY,
    CourseName VARCHAR(50),
    Credits INT
);


CREATE TABLE Enrollment (
    StudentID CHAR(6),
    CourseID CHAR(6),
    Score FLOAT,
    PRIMARY KEY (StudentID, CourseID),
    FOREIGN KEY (StudentID) REFERENCES Student(StudentID),
    FOREIGN KEY (CourseID) REFERENCES Course(CourseID)
);


INSERT INTO Department VALUES
('IT','Information Technology'),
('BA','Business Administration'),
('ACC','Accounting');

INSERT INTO Student VALUES
('S00001','Nguyen An','Male','2003-05-10','IT'),
('S00002','Tran Binh','Male','2003-06-15','IT'),
('S00003','Le Hoa','Female','2003-08-20','BA'),
('S00004','Pham Minh','Male','2002-12-12','ACC'),
('S00005','Vo Lan','Female','2003-03-01','IT'),
('S00006','Do Hung','Male','2002-11-11','BA'),
('S00007','Nguyen Mai','Female','2003-07-07','ACC'),
('S00008','Tran Phuc','Male','2003-09-09','IT');

INSERT INTO Course VALUES
('C00001','Database Systems',3),
('C00002','C Programming',3),
('C00003','Microeconomics',2),
('C00004','Financial Accounting',3);

INSERT INTO Enrollment VALUES
('S00001','C00001',8.5),
('S00001','C00002',7.0),
('S00002','C00001',6.5),
('S00003','C00003',7.5),
('S00004','C00004',8.0),
('S00005','C00001',9.0),
('S00006','C00003',6.0),
('S00007','C00004',7.0),
('S00008','C00001',5.5),
('S00008','C00002',6.5);

CREATE VIEW View_StudentBasic AS
SELECT
    s.StudentID,
    s.FullName,
    d.DeptName
FROM Student s
JOIN Department d ON d.DeptID = s.DeptID;

SELECT * FROM View_StudentBasic;

SET @idx_count := (
  SELECT COUNT(*)
  FROM information_schema.statistics
  WHERE table_schema = DATABASE()
    AND table_name = 'Student'
    AND index_name = 'idx_student_fullname'
);

SET @drop_idx_sql := IF(@idx_count > 0, 'DROP INDEX idx_student_fullname ON Student', 'SELECT 1');
PREPARE stmt_drop_idx FROM @drop_idx_sql;
EXECUTE stmt_drop_idx;
DEALLOCATE PREPARE stmt_drop_idx;

CREATE INDEX idx_student_fullname ON Student(FullName);

DROP PROCEDURE IF EXISTS GetStudentsIT;

DELIMITER //

CREATE PROCEDURE GetStudentsIT()
BEGIN
    SELECT
        s.StudentID,
        s.FullName,
        s.Gender,
        s.BirthDate,
        d.DeptName
    FROM Student s
    JOIN Department d ON d.DeptID = s.DeptID
    WHERE d.DeptName = 'Information Technology';
END //

DELIMITER ;

CALL GetStudentsIT();
DROP VIEW IF EXISTS View_StudentCountByDept;

CREATE VIEW View_StudentCountByDept AS
SELECT
    d.DeptName,
    COUNT(s.StudentID) AS TotalStudents
FROM Department d
LEFT JOIN Student s ON s.DeptID = d.DeptID
GROUP BY d.DeptID, d.DeptName;

SELECT
    DeptName,
    TotalStudents
FROM View_StudentCountByDept
ORDER BY TotalStudents DESC
LIMIT 1;
DROP PROCEDURE IF EXISTS GetTopScoreStudent;

DELIMITER //

CREATE PROCEDURE GetTopScoreStudent(IN p_CourseID CHAR(6))
BEGIN
    SELECT
        s.StudentID,
        s.FullName,
        d.DeptName,
        c.CourseID,
        c.CourseName,
        e.Score
    FROM Enrollment e
    JOIN Student s ON s.StudentID = e.StudentID
    JOIN Department d ON d.DeptID = s.DeptID
    JOIN Course c ON c.CourseID = e.CourseID
    WHERE e.CourseID = p_CourseID
      AND e.Score = (
          SELECT MAX(e2.Score)
          FROM Enrollment e2
          WHERE e2.CourseID = p_CourseID
      );
END //

DELIMITER ;
CALL GetTopScoreStudent('C00001');

DROP VIEW IF EXISTS View_IT_Enrollment_DB;

CREATE VIEW View_IT_Enrollment_DB AS
SELECT
    e.StudentID,
    s.FullName,
    d.DeptName,
    e.CourseID,
    e.Score
FROM Enrollment e
JOIN Student s ON s.StudentID = e.StudentID
JOIN Department d ON d.DeptID = s.DeptID
WHERE d.DeptName = 'Information Technology'
  AND e.CourseID = 'C00001'
WITH CHECK OPTION;
DROP PROCEDURE IF EXISTS UpdateScore_IT_DB;

DELIMITER //

CREATE PROCEDURE UpdateScore_IT_DB(
    IN p_StudentID CHAR(6),
    INOUT p_NewScore FLOAT
)
BEGIN
    IF p_NewScore > 10 THEN
        SET p_NewScore = 10;
    END IF;

    UPDATE View_IT_Enrollment_DB
    SET Score = p_NewScore
    WHERE StudentID = p_StudentID;
END //

DELIMITER ;
SET @sid = 'S00001';     
SET @newScore = 11.5;    
CALL UpdateScore_IT_DB(@sid, @newScore);

SELECT @sid AS StudentID, @newScore AS NewScore_AfterClamp;

SELECT *
FROM View_IT_Enrollment_DB
WHERE StudentID = @sid;
