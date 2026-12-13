const locationDao = require("../dao/location.dao");

class LocationService {
  async getAllLocations() {
    const locations = await locationDao.findAll();
    // Повертаємо у вигляді DTO-об'єктів
    return locations.map((l) => ({
      id: l.id,
      city: l.city,
      address: l.address,
    }));
  }

  async getLocationCars(locationId) {
    return await locationDao.getCarsByLocation(locationId);
  }

  async createLocation(locationData) {
    if (!locationData.city || !locationData.address) {
      throw new Error("Необхідно вказати city та address");
    }
    const newId = await locationDao.create(locationData);
    return { id: newId, ...locationData };
  }

  async updateLocation(id, locationData) {
    if (!locationData.city || !locationData.address) {
      throw new Error("Необхідно вказати city та address");
    }
    const affected = await locationDao.update(id, locationData);
    if (affected === 0) {
      throw new Error("Локацію з таким ID не знайдено");
    }
    return { id, ...locationData };
  }

  async deleteLocation(id) {
    const affected = await locationDao.delete(id);
    if (affected === 0) {
      throw new Error("Локацію з таким ID не знайдено");
    }
    return { message: "Локацію успішно видалено" };
  }

  async getUserRentedCars(userId) {
    return await locationDao.getCarsByUser(userId);
  }

  // --- ЛАБ 5 ---
  async addCarBrand(data) {
    if (!data.brandName) {
      throw new Error("Необхідно вказати brandName");
    }
    await locationDao.callAddCarBrand(data.brandName);
    return { message: "Бренд автомобіля успішно додано через процедуру" };
  }

  async addCarModelByNames(data) {
    const { brandName, className, modelName, year } = data;
    if (!brandName || !className || !modelName || !year) {
      throw new Error(
        "Необхідно вказати brandName, className, modelName та year",
      );
    }
    await locationDao.callAddCarModelByNames(
      brandName,
      className,
      modelName,
      year,
    );
    return { message: "Модель авто (зв'язок M:M) успішно створено" };
  }

  async generateTestBrands() {
    await locationDao.callGenerateTestBrands();
    return {
      message: "10 тестових брендів (Noname1..Noname10) успішно згенеровано",
    };
  }

  async getMaxDailyRate() {
    return await locationDao.callShowMaxDailyRate();
  }

  async splitCars() {
    await locationDao.callSplitCarsRandomly();
    return {
      message:
        "Автомобілі успішно розподілено по нових динамічних таблицях курсором",
    };
  }
}

module.exports = new LocationService();
