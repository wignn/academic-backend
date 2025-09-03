-- Create ENUM types
CREATE TYPE user_role AS ENUM ('admin', 'lecturer', 'student');
CREATE TYPE enrollment_status AS ENUM ('active', 'completed', 'dropped');
CREATE TYPE attendance_status AS ENUM ('present', 'absent', 'late', 'excused');
CREATE TYPE material_type AS ENUM ('pdf', 'video', 'link', 'document');

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Create users table
CREATE TABLE users (
                       id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
                       email VARCHAR(255) NOT NULL UNIQUE,
                       password VARCHAR(255) NOT NULL,
                       role user_role NOT NULL,
                       created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
                       updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

-- Create students table
CREATE TABLE students (
                          id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
                          user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
                          nim VARCHAR(20) NOT NULL UNIQUE,
                          name VARCHAR(255) NOT NULL,
                          faculty VARCHAR(255) NOT NULL,
                          major VARCHAR(255) NOT NULL,
                          semester INTEGER NOT NULL CHECK (semester > 0),
                          gpa DECIMAL(3,2) NOT NULL DEFAULT 0.00 CHECK (gpa >= 0.00 AND gpa <= 4.00),
                          total_sks INTEGER NOT NULL DEFAULT 0 CHECK (total_sks >= 0),
                          created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
                          updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

-- Create lecturers table
CREATE TABLE lecturers (
                           id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
                           user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
                           nip VARCHAR(20) NOT NULL UNIQUE,
                           name VARCHAR(255) NOT NULL,
                           faculty VARCHAR(255) NOT NULL,
                           department VARCHAR(255) NOT NULL,
                           expertise TEXT[] NOT NULL DEFAULT '{}',
                           created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
                           updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

-- Create courses table
CREATE TABLE courses (
                         id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
                         code VARCHAR(20) NOT NULL UNIQUE,
                         name VARCHAR(255) NOT NULL,
                         sks INTEGER NOT NULL CHECK (sks > 0),
                         semester INTEGER NOT NULL CHECK (semester > 0),
                         faculty VARCHAR(255) NOT NULL,
                         major VARCHAR(255) NOT NULL,
                         lecturer_id UUID NOT NULL REFERENCES lecturers(id) ON DELETE RESTRICT,
                         max_students INTEGER NOT NULL CHECK (max_students > 0),
                         description TEXT NOT NULL DEFAULT '',
                         created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
                         updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

-- Create enrollments table
CREATE TABLE enrollments (
                             id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
                             student_id UUID NOT NULL REFERENCES students(id) ON DELETE CASCADE,
                             course_id UUID NOT NULL REFERENCES courses(id) ON DELETE CASCADE,
                             enrolled_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
                             status enrollment_status NOT NULL DEFAULT 'active',
                             final_grade VARCHAR(5),
                             UNIQUE(student_id, course_id)
);

-- Create meetings table
CREATE TABLE meetings (
                          id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
                          course_id UUID NOT NULL REFERENCES courses(id) ON DELETE CASCADE,
                          week_number INTEGER NOT NULL CHECK (week_number > 0),
                          date TIMESTAMP WITH TIME ZONE NOT NULL,
                          topic VARCHAR(255) NOT NULL,
                          description TEXT,
                          UNIQUE(course_id, week_number)
);

-- Create attendance table
CREATE TABLE attendance (
                            id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
                            student_id UUID NOT NULL REFERENCES students(id) ON DELETE CASCADE,
                            meeting_id UUID NOT NULL REFERENCES meetings(id) ON DELETE CASCADE,
                            status attendance_status NOT NULL,
                            timestamp TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
                            notes TEXT,
                            UNIQUE(student_id, meeting_id)
);

-- Create course_materials table
CREATE TABLE course_materials (
                                  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
                                  meeting_id UUID NOT NULL REFERENCES meetings(id) ON DELETE CASCADE,
                                  title VARCHAR(255) NOT NULL,
                                  material_type material_type NOT NULL,
                                  url TEXT NOT NULL,
                                  description TEXT,
                                  uploaded_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

-- Create indexes for better performance
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_role ON users(role);
CREATE INDEX idx_students_user_id ON students(user_id);
CREATE INDEX idx_students_nim ON students(nim);
CREATE INDEX idx_students_faculty_major ON students(faculty, major);
CREATE INDEX idx_lecturers_user_id ON lecturers(user_id);
CREATE INDEX idx_lecturers_nip ON lecturers(nip);
CREATE INDEX idx_lecturers_faculty_department ON lecturers(faculty, department);
CREATE INDEX idx_courses_code ON courses(code);
CREATE INDEX idx_courses_lecturer_id ON courses(lecturer_id);
CREATE INDEX idx_courses_faculty_major ON courses(faculty, major);
CREATE INDEX idx_enrollments_student_id ON enrollments(student_id);
CREATE INDEX idx_enrollments_course_id ON enrollments(course_id);
CREATE INDEX idx_enrollments_status ON enrollments(status);
CREATE INDEX idx_meetings_course_id ON meetings(course_id);
CREATE INDEX idx_meetings_date ON meetings(date);
CREATE INDEX idx_attendance_student_id ON attendance(student_id);
CREATE INDEX idx_attendance_meeting_id ON attendance(meeting_id);
CREATE INDEX idx_attendance_status ON attendance(status);
CREATE INDEX idx_course_materials_meeting_id ON course_materials(meeting_id);
CREATE INDEX idx_course_materials_type ON course_materials(material_type);

-- Create trigger function for updated_at
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
RETURN NEW;
END;
$$ language 'plpgsql';

-- Create triggers for updated_at
CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_students_updated_at BEFORE UPDATE ON students FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_lecturers_updated_at BEFORE UPDATE ON lecturers FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_courses_updated_at BEFORE UPDATE ON courses FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- migrations/001_initial.down.sql
-- Drop triggers
DROP TRIGGER IF EXISTS update_courses_updated_at ON courses;
DROP TRIGGER IF EXISTS update_lecturers_updated_at ON lecturers;
DROP TRIGGER IF EXISTS update_students_updated_at ON students;
DROP TRIGGER IF EXISTS update_users_updated_at ON users;

-- Drop trigger function
DROP FUNCTION IF EXISTS update_updated_at_column();

-- Drop tables (in reverse order due to foreign key constraints)
DROP TABLE IF EXISTS course_materials;
DROP TABLE IF EXISTS attendance;
DROP TABLE IF EXISTS meetings;
DROP TABLE IF EXISTS enrollments;
DROP TABLE IF EXISTS courses;
DROP TABLE IF EXISTS lecturers;
DROP TABLE IF EXISTS students;
DROP TABLE IF EXISTS users;

-- Drop types
DROP TYPE IF EXISTS material_type;
DROP TYPE IF EXISTS attendance_status;
DROP TYPE IF EXISTS enrollment_status;
DROP TYPE IF EXISTS user_role;

-- Drop extension
DROP EXTENSION IF EXISTS "uuid-ossp";