//! A single forward pass over the encoded A4 sheets. JPEG bytes are never
//! accumulated in RAM. A partial PDF is never exposed as the final document.
use std::{
    fs::{self, File},
    io::{self, BufWriter, Read, Seek, SeekFrom, Write},
    path::Path,
};
fn invalid() -> io::Error {
    io::Error::new(io::ErrorKind::InvalidData, "Invalid print job")
}

pub fn build(dir: &Path, w: i32, h: i32, count: i32) -> io::Result<()> {
    if !(1..=8192).contains(&w) || !(1..=8192).contains(&h) || !(1..=4096).contains(&count) {
        return Err(invalid());
    }
    let temp = dir.join("course.part");
    let target = dir.join("course.pdf");
    if target.exists() {
        return Err(io::ErrorKind::AlreadyExists.into());
    }
    let mut out = BufWriter::new(File::create_new(&temp)?);
    let result = write_pdf(&mut out, dir, w, h, count);
    drop(out);
    if let Err(e) = result.and_then(|_| fs::rename(&temp, &target)) {
        let _ = fs::remove_file(temp);
        return Err(e);
    }
    Ok(())
}

fn write_pdf(out: &mut BufWriter<File>, dir: &Path, w: i32, h: i32, count: i32) -> io::Result<()> {
    let mut offsets = Vec::with_capacity(3 * count as usize + 2);
    out.write_all(b"%PDF-1.4\n%\xe2\xe3\xcf\xd3\n")?;
    offsets.push(out.stream_position()?);
    writeln!(out, "1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj")?;
    offsets.push(out.stream_position()?);
    write!(out, "2 0 obj\n<< /Type /Pages /Count {count} /Kids [")?;
    for i in 0..count {
        write!(out, "{} 0 R ", 3 + 3 * i)?;
    }
    writeln!(out, "] >>\nendobj")?;
    for i in 0..count {
        let path = dir.join(format!("{i}.jpg"));
        let mut page = File::open(path)?;
        let size = page.metadata()?.len();
        if !(4..=32 * 1024 * 1024).contains(&size) {
            return Err(invalid());
        }
        let mut marker = [0; 2];
        page.read_exact(&mut marker)?;
        if marker != [255, 216] {
            return Err(invalid());
        }
        page.seek(SeekFrom::End(-2))?;
        page.read_exact(&mut marker)?;
        if marker != [255, 217] {
            return Err(invalid());
        }
        page.rewind()?;
        let id = 3 + 3 * i;
        offsets.push(out.stream_position()?);
        writeln!(out,"{id} 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595.28 841.89] /Resources << /XObject << /Sheet {} 0 R >> >> /Contents {} 0 R >>\nendobj",id+1,id+2)?;
        offsets.push(out.stream_position()?);
        writeln!(out,"{} 0 obj\n<< /Type /XObject /Subtype /Image /Width {w} /Height {h} /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode /Length {size} >>\nstream",id+1)?;
        if io::copy(&mut page, out)? != size {
            return Err(invalid());
        }
        writeln!(out, "\nendstream\nendobj")?;
        offsets.push(out.stream_position()?);
        let command = "q 595.28 0 0 841.89 0 0 cm /Sheet Do Q\n";
        writeln!(
            out,
            "{} 0 obj\n<< /Length {} >>\nstream\n{command}endstream\nendobj",
            id + 2,
            command.len()
        )?;
    }
    let xref = out.stream_position()?;
    if xref > 9_999_999_999 {
        return Err(invalid());
    }
    let size = offsets.len() + 1;
    writeln!(out, "xref\n0 {size}\n0000000000 65535 f ")?;
    for pos in offsets {
        writeln!(out, "{pos:010} 00000 n ")?;
    }
    writeln!(
        out,
        "trailer\n<< /Size {size} /Root 1 0 R >>\nstartxref\n{xref}\n%%EOF"
    )?;
    out.flush()?;
    out.get_ref().sync_all()
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn document() {
        let dir = std::env::temp_dir().join(format!("khattati-test-{}", std::process::id()));
        fs::create_dir(&dir).unwrap();
        fs::write(dir.join("0.jpg"), [255, 216, 255, 217]).unwrap();
        assert!(build(&dir, 1, 1, 2).is_err());
        assert!(!dir.join("course.pdf").exists() && !dir.join("course.part").exists());
        fs::write(dir.join("1.jpg"), [255, 216, 0, 0]).unwrap();
        assert!(build(&dir, 1, 1, 2).is_err());
        fs::write(dir.join("1.jpg"), [255, 216, 255, 217]).unwrap();
        build(&dir, 1, 1, 2).unwrap();
        let data = fs::read(dir.join("course.pdf")).unwrap();
        let text = String::from_utf8_lossy(&data);
        let table = text.split("\nxref\n").nth(1).unwrap();
        for (index, line) in table.lines().skip(2).take(8).enumerate() {
            let pos = line[..10].parse::<usize>().unwrap();
            assert!(data[pos..].starts_with(format!("{} 0 obj", index + 1).as_bytes()));
        }
        fs::remove_dir_all(dir).unwrap();
    }
}
