///|
#derive(Eq, Debug)
pub(all) struct FormatInfo {
  name : String
  version : String
  description : String?
}

///|
pub extend FormatInfo with Eq::{not_equal, equal}

///|
pub extend FormatInfo with Debug::{to_repr}

///|
#alias(new, pending_deprecated="Use `FormatInfo(...)` instead")
pub fn FormatInfo::FormatInfo(
  name~ : String,
  version~ : String,
  description? : String,
) -> FormatInfo {
  { name, version, description, }
}

///|
pub fn FormatInfo::to_string(self : FormatInfo) -> String {
  match self.description {
    Some(desc) => "\{self.name}@\{self.version}: \{desc}"
    None => "\{self.name}@\{self.version}"
  }
}

///|
pub impl Printable for FormatInfo with fn to_string(self) {
  self.to_string()
}

///|
#derive(Debug)
struct FormatRegistry {
  readers : Array[FormatInfo]
  writers : Array[FormatInfo]
}

///|
pub extend FormatRegistry with Debug::{to_repr}

///|
#alias(new, pending_deprecated="Use `FormatRegistry(...)` instead")
pub fn FormatRegistry::FormatRegistry() -> FormatRegistry {
  { readers: [], writers: [], }
}

///|
pub fn FormatRegistry::add_reader(
  self : FormatRegistry,
  info : FormatInfo,
) -> Unit {
  self.readers.push(info)
}

///|
pub fn FormatRegistry::add_writer(
  self : FormatRegistry,
  info : FormatInfo,
) -> Unit {
  self.writers.push(info)
}

///|
pub fn FormatRegistry::readers(self : FormatRegistry) -> Array[FormatInfo] {
  self.readers.copy()
}

///|
pub fn FormatRegistry::writers(self : FormatRegistry) -> Array[FormatInfo] {
  self.writers.copy()
}

///|
pub fn FormatRegistry::default_reader(self : FormatRegistry) -> FormatInfo? {
  self.readers.get(0)
}

///|
pub fn FormatRegistry::default_writer(self : FormatRegistry) -> FormatInfo? {
  self.writers.get(0)
}

///|
pub fn FormatRegistry::find_reader(
  self : FormatRegistry,
  name : StringView,
  version? : String,
) -> FormatInfo? {
  self.readers
  .search_by(info => {
    name.equal_to_string(info.name) &&
    (version is None || Some(info.version) == version)
  })
  .map(i => self.readers[i])
}

///|
pub fn FormatRegistry::find_writer(
  self : FormatRegistry,
  name : StringView,
  version? : String,
) -> FormatInfo? {
  self.writers
  .search_by(info => {
    name.equal_to_string(info.name) &&
    (version is None || Some(info.version) == version)
  })
  .map(i => self.writers[i])
}
