#ifndef SAVES_HANDLER
#define SAVES_HANDLER

#include "../../logger/logger.hpp"
#include <cstdint>
#include <cstdlib>
#include <string>
#include <fstream>
#include <vector>

#define FAILED_TO_OPEN 1
#define INVALID_SIZE 2

namespace target_values{
    /**
     * \brief Saves target values.
     * \note To change the path to the saves see SAVE_FILE_NAME and TARGET_VALUES_PATH
     *  environmental variables in .env file inside the project's root folder
     * 
     * \param params Target values to be stored
     */
    void save_target_values(std::vector<uint8_t>& params);

    /**
     * \brief Reads saved target values
     * 
     * \param out The pointer to the vector where the read values will be stored
     * \return 0 if the values were read succssesfully; 1 if an error occured
     */
    uint8_t read_target_values(std::vector<uint8_t>* out);
};

#endif