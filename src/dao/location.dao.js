const pool = require("../config/db");

class LocationDAO {
  // Отримати всі локації
  async findAll() {
    const [rows] = await pool.query("SELECT * FROM locations");
    return rows;
  }

  // Зв'язок 1:M — отримати всі авто на конкретній стоянці
  async getCarsByLocation(locationId) {
    const [rows] = await pool.query(
      `SELECT c.id, c.license_plate, c.mileage, c.status, cm.model_name, cb.brand_name
       FROM cars c
       JOIN locations l ON c.location_id = l.id
       JOIN car_models cm ON c.model_id = cm.id
       JOIN car_brands cb ON cm.brand_id = cb.id
       WHERE l.id = ?`,
      [locationId],
    );
    return rows;
  }

  // Створення нової локації (POST)
  async create(locationData) {
    const { city, address, zip_code } = locationData;
    const [result] = await pool.query(
      "INSERT INTO locations (city, address, zip_code) VALUES (?, ?, ?)",
      [city, address, zip_code || null],
    );
    return result.insertId;
  }

  // Оновлення локації (PUT)
  async update(id, locationData) {
    const { city, address, zip_code } = locationData;
    const [result] = await pool.query(
      "UPDATE locations SET city = ?, address = ?, zip_code = ? WHERE id = ?",
      [city, address, zip_code || null, id],
    );
    return result.affectedRows;
  }

  // Видалення локації (DELETE)
  async delete(id) {
    const [result] = await pool.query("DELETE FROM locations WHERE id = ?", [
      id,
    ]);
    return result.affectedRows;
  }

  // Зв'язок M:M через стикувальну таблицю rentals (автомобілі, які орендував користувач)
  async getCarsByUser(userId) {
    const [rows] = await pool.query(
      `SELECT DISTINCT c.id, c.license_plate, cm.model_name, cb.brand_name, r.start_date, r.end_date, r.total_price
       FROM cars c
       JOIN rentals r ON c.id = r.car_id
       JOIN car_models cm ON c.model_id = cm.id
       JOIN car_brands cb ON cm.brand_id = cb.id
       WHERE r.user_id = ?`,
      [userId],
    );
    return rows;
  }

  // --- ЛАБ 5: Виклики збережених процедур ---
  async callAddCarBrand(brandName) {
    const [result] = await pool.query("CALL AddCarBrand(?)", [brandName]);
    return result;
  }

  async callAddCarModelByNames(brandName, className, modelName, year) {
    const [result] = await pool.query("CALL AddCarModelByNames(?, ?, ?, ?)", [
      brandName,
      className,
      modelName,
      year,
    ]);
    return result;
  }

  async callGenerateTestBrands() {
    const [result] = await pool.query("CALL GenerateTestBrands()");
    return result;
  }

  async callShowMaxDailyRate() {
    const [result] = await pool.query("CALL ShowMaxDailyRate()");
    return result[0];
  }

  async callSplitCarsRandomly() {
    const [result] = await pool.query("CALL SplitCarsRandomly()");
    return result;
  }
}

module.exports = new LocationDAO();
