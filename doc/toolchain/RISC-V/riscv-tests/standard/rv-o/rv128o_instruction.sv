/*
 * Copyright 2020 Google LLC
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *      http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

// LOAD/STORE instructions
`DEFINE_INSTRUCTION(LQ,      I_FORMAT, LOAD, RV128O)
`DEFINE_INSTRUCTION(LDU,     I_FORMAT, LOAD, RV128O)
`DEFINE_INSTRUCTION(SQ,      S_FORMAT, STORE, RV128O)
// SHIFT instructions
`DEFINE_INSTRUCTION(SLLI,    I_FORMAT, SHIFT, RV128O)
`DEFINE_INSTRUCTION(SRLI,    I_FORMAT, SHIFT, RV128O)
`DEFINE_INSTRUCTION(SRAI,    I_FORMAT, SHIFT, RV128O)
`DEFINE_INSTRUCTION(SLLD,    R_FORMAT, SHIFT, RV128O)
`DEFINE_INSTRUCTION(SRLD,    R_FORMAT, SHIFT, RV128O)
`DEFINE_INSTRUCTION(SRAD,    R_FORMAT, SHIFT, RV128O)
`DEFINE_INSTRUCTION(SLLID,   I_FORMAT, SHIFT, RV128O)
`DEFINE_INSTRUCTION(SRLID,   I_FORMAT, SHIFT, RV128O)
`DEFINE_INSTRUCTION(SRAID,   I_FORMAT, SHIFT, RV128O)
// ARITHMETIC instructions
`DEFINE_INSTRUCTION(ADDD,    R_FORMAT, ARITHMETIC, RV128O)
`DEFINE_INSTRUCTION(ADDID,   I_FORMAT, ARITHMETIC, RV128O)
`DEFINE_INSTRUCTION(SUBD,    R_FORMAT, ARITHMETIC, RV128O)
