DROP PROCEDURE IF EXISTS AdmitPatient;
DROP PROCEDURE IF EXISTS FindAvailableBed;
DROP TABLE IF EXISTS Appointments;
DROP TABLE IF EXISTS Beds;
DROP TABLE IF EXISTS Departments;
DROP TABLE IF EXISTS Doctors;
DROP TABLE IF EXISTS Patients;

CREATE TABLE Patients (
    patient_id INT          NOT NULL PRIMARY KEY,
    full_name  VARCHAR(100) NOT NULL
);

CREATE TABLE Doctors (
    doctor_id  INT          NOT NULL PRIMARY KEY,
    full_name  VARCHAR(100) NOT NULL
);

CREATE TABLE Departments (
    dept_id   INT          NOT NULL PRIMARY KEY,
    dept_name VARCHAR(100) NOT NULL
);

CREATE TABLE Beds (
    bed_id     INT NOT NULL PRIMARY KEY,
    dept_id    INT NOT NULL,
    patient_id INT NULL,
    FOREIGN KEY (dept_id)    REFERENCES Departments(dept_id),
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id)
);

CREATE TABLE Appointments (
    appt_id    INT      NOT NULL AUTO_INCREMENT PRIMARY KEY,
    patient_id INT      NOT NULL,
    doctor_id  INT      NOT NULL,
    dept_id    INT      NOT NULL,
    appt_time  DATETIME NOT NULL,
    bed_id     INT      NOT NULL,
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id),
    FOREIGN KEY (doctor_id)  REFERENCES Doctors(doctor_id),
    FOREIGN KEY (dept_id)    REFERENCES Departments(dept_id),
    FOREIGN KEY (bed_id)     REFERENCES Beds(bed_id)
);

INSERT INTO Patients VALUES
(1, 'Nguyen Van An'),
(2, 'Tran Thi Binh'),
(3, 'Le Van Cuong'),
(4, 'Pham Thi Dung');

INSERT INTO Doctors VALUES
(10, 'Dr. Minh'),
(11, 'Dr. Lan');

INSERT INTO Departments VALUES
(1, 'Cardiology'),
(2, 'Neurology'),
(9, 'Empty Dept');

INSERT INTO Beds VALUES
(101, 1, NULL),
(102, 1, 2),
(103, 2, NULL),
(104, 2, NULL);

DELIMITER //

CREATE PROCEDURE FindAvailableBed(
    IN  p_dept_id INT,
    OUT p_bed_id  INT
)
BEGIN
    SELECT bed_id INTO p_bed_id
      FROM Beds
     WHERE dept_id    = p_dept_id
       AND patient_id IS NULL
     LIMIT 1
       FOR UPDATE;
END //

CREATE PROCEDURE AdmitPatient(
    IN  p_patient_id INT,
    IN  p_doctor_id  INT,
    IN  p_appt_time  DATETIME,
    IN  p_dept_id    INT,
    OUT p_status     VARCHAR(200)
)
BEGIN
    DECLARE v_bed_id INT DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status = 'That bai: Loi he thong, giao dich da duoc hoan tac.';
    END;

    IF NOT EXISTS (SELECT 1 FROM Departments WHERE dept_id = p_dept_id) THEN
        SET p_status = 'Tu choi: Khoa khong ton tai.';
        LEAVE proc;
    END IF;

    IF EXISTS (SELECT 1 FROM Beds WHERE patient_id = p_patient_id) THEN
        SET p_status = 'Tu choi: Benh nhan dang luu tru.';
        LEAVE proc;
    END IF;

    START TRANSACTION;

        CALL FindAvailableBed(p_dept_id, v_bed_id);

        IF v_bed_id IS NULL THEN
            ROLLBACK;
            SET p_status = 'Tu choi: Khoa hien da het giuong.';
            LEAVE proc;
        END IF;

        UPDATE Beds
           SET patient_id = p_patient_id
         WHERE bed_id = v_bed_id;

        INSERT INTO Appointments (patient_id, doctor_id, dept_id, appt_time, bed_id)
        VALUES (p_patient_id, p_doctor_id, p_dept_id, p_appt_time, v_bed_id);

    COMMIT;

    SET p_status = CONCAT('Thanh cong: Benh nhan nhan phong ', v_bed_id, '.');
END //

DELIMITER ;

CALL AdmitPatient(1, 10, NOW(), 1, @status);
SELECT @status AS ket_qua;

CALL AdmitPatient(3, 11, NOW(), 2, @status);
SELECT @status AS ket_qua;

CALL AdmitPatient(2, 10, NOW(), 1, @status);
SELECT @status AS ket_qua;

CALL AdmitPatient(4, 10, NOW(), 9, @status);
SELECT @status AS ket_qua;

SELECT b.bed_id, b.dept_id, b.patient_id, p.full_name
  FROM Beds b LEFT JOIN Patients p USING (patient_id)
 ORDER BY b.bed_id;

SELECT a.appt_id, a.patient_id, p.full_name, a.doctor_id, a.dept_id, a.bed_id, a.appt_time
  FROM Appointments a JOIN Patients p USING (patient_id)
 ORDER BY a.appt_id;
